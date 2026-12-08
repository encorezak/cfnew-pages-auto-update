# CFnew Auto Update for Cloudflare Pages

This repository mirrors the latest official [CFnew release](https://github.com/byJoey/cfnew/releases/latest) into `site/`. Cloudflare Pages deploys the `main` branch to [cfnew-pages-v2.pages.dev](https://cfnew-pages-v2.pages.dev/).

## Update flow

1. GitHub Actions checks once per day at 09:17 Beijing time (01:17 UTC). It can also be run manually using **Auto Update CFNEW → Run workflow**.
2. The workflow compares the upstream tag with `.cfnew-release-version` using the GitHub API. The checkout is skipped when the tags match.
3. For a new release, the script verifies `Pages.zip` and its root `_worker.js` against the upstream `SHA256SUMS.txt` before replacing `site/` and pushing the release commit.
4. The workflow checks Cloudflare's GitHub result for the release commit and makes an HTTPS request to the project's default `.pages.dev` domain. With no new release, it checks the existing release commit and endpoint without creating a deployment.

The Cloudflare check reports whether that commit deployed successfully. The default-domain request checks HTTPS availability. Neither check tests VLESS credentials or confirms that a later manual rollback is serving that same commit.

## Pages configuration

Use Git integration with `main` as the production branch, no build command, and `site` as the output directory. Set the production compatibility date to `2026-01-20`, configure the node UUID with variable `u`, and bind your KV namespace as `C` if needed. The default Pages domain can be used in the client and the CFnew panel.
