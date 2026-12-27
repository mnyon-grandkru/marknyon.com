# Deploy marknyon.com (Coming Soon)

## Current production setup (Nov 30, 2026)

Live since Nov 30, 2026 about 5:28pm ET. Worker **`marknyon-com`** (account `120d0baf442854f3f9b21e237688ae98`) serves `public/` as static assets through two **zone Worker routes** on the `marknyon.com` zone (`fd6b5bbe67ed4eae5153dd939050cc0c`):

| Route | Route id |
|-------|----------|
| `marknyon.com/*` | `eec49dcb5d6a43dc89a6b6fd8595c14c` |
| `www.marknyon.com/*` | `8f156a4e530d4eadb42a926673f7959f` |

Config: `wrangler.routes.jsonc`. No DNS records changed. The existing proxied records stay as they are, and the routes intercept requests before Cloudflare tries the origin:

| Record | Value (unchanged) |
|--------|-------------------|
| `A marknyon.com` | `162.255.119.53` (Namecheap URL forward, proxied) |
| `CNAME www.marknyon.com` | `parkingpage.namecheap.com` (proxied) |

**Why the site was down (522 / 525):** no Worker was ever deployed to the Grand Kru account (the CI deploy never had `CLOUDFLARE_API_TOKEN`), so Cloudflare sent traffic to the old Namecheap origins. `162.255.119.53` only answers plain HTTP, so it timed out (522), and `parkingpage.namecheap.com` failed the TLS handshake (525).

### Redeploy

Needs a token with Account Workers Scripts Write plus Zone Workers Routes Write and Zone Read on `marknyon.com`, read from Doppler at run time (never written to disk):

```bash
CLOUDFLARE_API_TOKEN=<from Doppler at run time> npx wrangler deploy -c wrangler.routes.jsonc
```

### Roll back

Delete the two routes (dashboard: marknyon.com zone, Workers Routes, or `DELETE /zones/<zone>/workers/routes/<route id>`). Traffic then goes back to the unchanged DNS records (and the old 522/525). Optionally delete the `marknyon-com` Worker.

---

## Earlier notes (Sept 2026)

Worker name: **`marknyon-com`**  
Account ID: **`120d0baf442854f3f9b21e237688ae98`** (Mark@grandkru.com)

## Interim preview (live now)

A temporary Workers preview is deployed while account-level deploy credentials are pending:

| URL | Status |
|-----|--------|
| https://marknyon-com.scarce-somersault.workers.dev | **200** — Coming Soon page (browser verified) |
| https://marknyon-com.mark-120.workers.dev | **404** — not deployed on Grand Kru account yet |
| https://www.marknyon.com | **525** — origin down, no Worker attached |
| https://marknyon.com | **522** — origin down, no Worker attached |

Temporary preview expires in ~60 minutes unless claimed. Claim URL (sign in to Grand Kru account to keep it):

https://dash.cloudflare.com/claim-preview?claimToken=qv0c-KA2e45qf5TmljLQM9PQqyTEMPh4wCl0h9X1KjY

## Production deploy (Grand Kru account)

### 1. GitHub repository secrets

Add these to **mnyon-grandkru/marknyon.com** → Settings → Secrets and variables → Actions:

| Secret | Value |
|--------|-------|
| `CLOUDFLARE_API_TOKEN` | API token with **Account → Workers Scripts → Edit** and **Account → Account Settings → Read** (see below) |
| `CLOUDFLARE_ACCOUNT_ID` | `120d0baf442854f3f9b21e237688ae98` |

Create token: https://dash.cloudflare.com/profile/api-tokens → **Create Custom Token**

Suggested permissions:

- Account → Workers Scripts → Edit
- Account → Workers Routes → Edit (custom domains)
- Account → Account Settings → Read
- Zone → DNS → Edit (for `marknyon.com`, if wrangler does not auto-create records)

**Note:** Doppler tokens `CLOUDFLARE_ZONE_EDIT_API_TOKEN` and `CLOUDFLARE_ZERO_TRUST_API_TOKEN` are zone-scoped and **cannot** deploy Workers (verified).

### 2. Merge PR #18, then CI deploys

Merge [PR #18](https://github.com/mnyon-grandkru/marknyon.com/pull/18). Push to `main` runs `.github/workflows/deploy-cloudflare.yml` (tests + `npm run deploy`).

Expected URL after first deploy (`npm run deploy`):

- https://marknyon-com.mark-120.workers.dev

Optional second step — attach custom domains (after workers.dev is verified):

```bash
npm run deploy:domains   # uses wrangler.custom-domains.jsonc
```

Then verify `https://marknyon.com` and `https://www.marknyon.com`.

### 3. Manual deploy (alternative)

```bash
npm ci
npm test
export CLOUDFLARE_ACCOUNT_ID=120d0baf442854f3f9b21e237688ae98
export CLOUDFLARE_API_TOKEN=<Workers Scripts Edit token>
npm run deploy
```

Or: `npx wrangler login` (browser OAuth) then `npm run deploy`.

### Verify

```bash
curl -sI https://marknyon-com.mark-120.workers.dev | head -1
curl -s https://marknyon-com.mark-120.workers.dev | grep -i "Coming soon"
curl -sI https://www.marknyon.com | head -1
```
