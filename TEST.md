# Test log

## 2026-12-28: first build, n8n 3.7.6

Source project (built with `build-source-project.sh`):
- All 3 services SUCCESS. n8n log: `Version: 3.7.6`, migrations ran on Postgres, "Editor is now accessible via https://...".
- Runners: `Registered runner "launcher-javascript"` and `"launcher-python"` in the n8n log. Broker over
  Railway's private network (IPv6) with `N8N_RUNNERS_BROKER_LISTEN_ADDRESS=::` works.
  (First runner readiness check failed with "no such host" for a few seconds while private DNS came up; it retried and connected.)
- Owner setup via `/rest/owner/setup`, login OK.
- Workflow Webhook -> Code (JavaScript) -> Code (Python, native) activated. `GET /webhook/rt` -> `{"js":42,"py":45}` 200.

0.5 GB (Free plan) check on the source project:
- **Without heap sizing: FAIL.** n8n crashed at startup: `FATAL ERROR: Ineffective mark-compacts near heap limit
  Allocation failed - JavaScript heap out of memory` (heap stuck at ~250 MB).
- Fix: start command reads `/sys/fs/cgroup/memory.max`; under 1.6 GB and no `NODE_OPTIONS` set, it sets
  `--max-old-space-size` to 75% of the limit (384 MB at 0.5 GB).
- With the fix: SUCCESS, healthcheck `/healthz/readiness` passed, webhook 200. 40 parallel webhook runs: 40 x 200,
  no FATAL/OOM in n8n or runner logs.

Fresh-user test (template deployed into a new empty project, like a user would):
- All 3 services SUCCESS. `/` 200, `/healthz/readiness` `{"status":"ok"}`.
- Owner setup, JS + Python workflow, webhook `{"js":42,"py":45}` 200.
- Then all services limited to 0.5 GB / 1 vCPU and redeployed: all SUCCESS; login 200 (data kept in Postgres),
  webhook still 200, no heap errors.
- Test project deleted afterwards.

Not tested: Railway metrics (API returned "Not Authorized" for our token), so memory use wasn't measured.

## 2026-12-28 (later): 1 GB (Trial) check

- Fresh deploy from the published template `n8n-postgres-task-runners`: all 3 SUCCESS.
- All services at 1 GB / 2 vCPU + new deployments: SUCCESS, `/healthz/readiness` ok, owner setup, JS + Python workflow
  `{"js":42,"py":45}`, 40 parallel webhook runs all 200, no heap errors. PASS
- Test project deleted.

## 2026-12-31 / 2027-01-01: update 3.7.6 -> 3.7.9 (n8n and runners)

Template `n8n-postgres-task-runners`: both images changed in the composer to 3.7.9 (digest-pinned) and applied.
- Fresh deploy from the template into an empty project, zero inputs: all 3 services SUCCESS.
- All 3 services limited to 0.5 GB / 1 vCPU + new deployments before the first-run setup: all SUCCESS. Log: `Version: 3.7.9`,
  runners `launcher-javascript` and `launcher-python` registered. `/healthz/readiness` ok. PASS
- Owner setup + login, webhook -> JS -> Python workflow: `{"js":42,"py":45}`. 40 parallel webhook runs: all 200. PASS
- Restart (new deployment of n8n): readiness ok, login 200, workflow `{"js":42,"py":45}`. For a few seconds right after the
  restart one run returned "Error in workflow" until the runners reconnected (they retry every 5 s); then all fine. PASS
- Logs: no FATAL / heap / out-of-memory / kill lines in any service. PASS
- New deprecation notes in the n8n log (no effect today): `WEBHOOK_URL` -> use `N8N_WEBHOOK_URL`, and "Running n8n
  outside a container is deprecated" (n8n's container detection on Railway). To watch in later n8n versions.
- Test project deleted.
