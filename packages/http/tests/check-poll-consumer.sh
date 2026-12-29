#!/bin/sh
# A same-package test cannot reproduce the block_expand error on effectful callers.
# Run from the checkout with the dependencies in the Bloodkit lock already cached.
set -eu
here=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
root=$(cd "$here/../../.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/packages/http" "$work/consumer/src"
cp "$root/blood-toolchain.toml" "$root/package.lock" "$work/"
cp -R "$here/../package.blood" "$here/../src" "$work/packages/http/"
cp "$here/poll_consumer.blood.fixture" "$work/consumer/src/main.blood"
cd "$work"
cat >workspace.blood <<'WORKSPACE'
Workspace { members: ["packages/http", "consumer"], toolchain: "0.0.23" }
WORKSPACE
cat >consumer/package.blood <<'PACKAGE'
Package {
    name: "poll_consumer"
    version: "0.1.0"
    entry: "poll_consumer.main"
    caps: [.Net, .Clock, .Stdio, .Env, .Random, .Scheduler, .Fs]
    deps: [
        Dep { name: "bloodkit.http", caps: [.Net, .Clock, .Random, .Scheduler, .Fs] }
    ]
}
PACKAGE
blood pkg lock --offline
blood check
blood build poll_consumer.main --dev -o "$work/poll-consumer"
python3 - <<'PY'
from http.client import HTTPConnection
from select import select
from subprocess import PIPE, Popen

for args, expected in [([], b"done"), (["unbounded"], b"ok")]:
    with Popen(["./poll-consumer", *args], stdout=PIPE) as server:
        try:
            if not select([server.stdout], [], [], 5)[0]:
                raise RuntimeError("no loopback port")
            client = HTTPConnection("127.0.0.1", int(server.stdout.readline()), timeout=3)
            client.request("GET", "/run", headers={"Connection": "close"})
            reply = client.getresponse()
            if reply.status != 200 or reply.read() != expected:
                raise RuntimeError("wrong poll response")
            client.close()
            if not args and server.wait(timeout=3) != 0:
                raise RuntimeError("bounded server failed")
        finally:
            if server.poll() is None:
                server.terminate()
PY
