# Cloudflare Workers Builds CI (marknyon.com)

Follows the [`stripper.grandkru.com` CI pilot pattern](https://github.com/mnyon-grandkru/stripper.grandkru.com/blob/main/docs/ci-cloudflare-fallback.md): shared shell scripts plus a dedicated Workers Builds worker that runs checks only (no production deploy).

## How CI runs

| Piece | Role |
| --- | --- |
| `scripts/ci-checks.sh` | Single source of truth for checks from `.github/workflows/static.yml` (`test` job) |
| `scripts/ci-provider.sh` | Reads `CI_PROVIDER` and runs `ci-checks.sh` |
| `scripts/cf-noop-deploy.sh` | Satisfies Workers Builds deploy step without publishing a Worker |

```
Workers Builds (marknyon-com-ci-pilot)  →  CI_PROVIDER=cloudflare  →  ci-provider.sh  →  ci-checks.sh
GitHub Actions (fallback)             →  default github-actions label  →  same checks
```

Production deploy stays in `.github/workflows/deploy-cloudflare.yml` (unchanged by the CI port).

## Pilot Worker dashboard settings (`marknyon-com-ci-pilot`)

Use a **dedicated** Worker for CI. Do **not** connect Workers Builds on production `marknyon-com` or change `wrangler.jsonc` / custom domain settings.

| Setting | Value |
| --- | --- |
| Worker name | `marknyon-com-ci-pilot` |
| Repository | `mnyon-grandkru/marknyon.com` |
| Production branch | `main` |
| Preview builds | **On** (PR checks) |
| **Build command** | `CI_PROVIDER=cloudflare bash scripts/ci-provider.sh` |
| **Deploy command** | `bash scripts/cf-noop-deploy.sh` |
| **Preview deploy command** | `bash scripts/cf-noop-deploy.sh` |
| Node.js version | **26** in the build image (Workers Builds defaults to Node.js **24** unless overridden) |
| **Build variables** | `NODE_VERSION` = `26` under **Settings → Build → Build variables and secrets** (required for the Node check to pass) |
| Routes / custom domains | none |
| workers.dev | disabled for the pilot |
| Secrets | none required for checks |

`ci-provider.sh` sets `CI_NODE_MAJOR=26` when `CI_PROVIDER=cloudflare`; that value only drives the version assertion in `ci-checks.sh`, it does not change the Node binary in the build container.

GitHub Actions `static.yml` uses Node **20** via `CI_NODE_MAJOR=20` when invoking `scripts/ci-provider.sh`.

## Local verification

```bash
bash scripts/ci-checks.sh
CI_PROVIDER=cloudflare bash scripts/ci-provider.sh
```

## Rollback

Disconnect or delete only the `marknyon-com-ci-pilot` Workers Builds connection. Revert the PR to remove scripts and workflow changes.