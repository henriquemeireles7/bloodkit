## Summary

<!-- Describe what this change does and why. Link any related issue. -->

## Affected Packages

- [ ] `bloodkit.http` / `bloodkit.sqlite` / `bloodkit.mcp` / `bloodkit.mcp_client`
- [ ] `bloodkit.proc` / `bloodkit.vault` / `bloodkit.otel_sink` / `bloodkit.resilience`
- [ ] `bloodkit.browser` / `bloodkit.visual` / `bloodkit.extract` / `bloodkit.search` / `bloodkit.queue`
- [ ] `bloodkit.crawl` / `bloodkit.crawl_cli` / pure (`color`, `tz`, `resilience_core`)
- [ ] Docs / examples / repo hygiene only

## Invariant & Verification Checklist

- [ ] `blood check && blood test` passes locally
- [ ] `sh scripts/check-layer-wall.sh` passes (zero higher-layer imports)
- [ ] Pure packages (`color`, `tz`, `resilience_core`) remain `caps: []`
- [ ] Any capability change in `package.blood` is minimal and justified above
- [ ] Regression test added for bug fixes or security/SSRF/injection hardening
- [ ] Zero secrets, `.env` files, or workstation-specific paths committed
