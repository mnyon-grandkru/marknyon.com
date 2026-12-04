# MarkNyon.com delivery lifecycle

Drafted December 3, 2026. Use this page to prepare and verify a change. Product approval, live behavior and operational handoff still require evidence for each release.

## Intended outcome

Find relevant work and open an appropriate contact path.

## System and environments

Cloudflare maps both apex and www routes to the site Worker. The repo also contains a GitHub Pages workflow. Identify the canonical publication path before changing routing or making claims about both releases.

Confirm the selected public or review deployment with its maintainer and pin the version in the release issue.

## Planning and design

For a new change, identify the primary task and the consequence if portfolio accuracy, link durability and canonical domain routing fails. Add a user-facing acceptance check and a recovery check to the existing work item. When a change alters routing, storage, a dependency or a publishing rule, document the prior design, the selected option and the implications in the repository. Confirm who owns the change and who makes the release decision.

## Build, review and release

Check apex and www behavior, outbound work links, keyboard navigation and contact affordances. Compare the selected artifact with the site content. Record the intended canonical URL and Worker version.

Before an owner accepts a release, record the scoped change, source revision, environment, verification result, deployment owner and previous approved version. After deployment, rerun the highest-value task and attach the result. If it fails, use the recovery steps for the actual hosting target. Confirm state and routing before marking the incident resolved. For code that changes user behavior, update the relevant user and operator documentation in the same change.

## Operation and retirement

Recheck pinned or linked work samples after each portfolio change and quarterly. Record the rollback target when changing routes.

After a failure, record impact, recovery and follow-up. Review ownership and outstanding risks monthly. At retirement, capture the owner decision, handling of routes and retained records, and the final verification.

## Existing repository references

- [DEPLOY.md](../DEPLOY.md)
- [PROJECT_STATE.md](PROJECT_STATE.md)
- [deploy-cloudflare.yml](../.github/workflows/deploy-cloudflare.yml)
- [static.yml](../.github/workflows/static.yml)

