# n8n on Railway (official images, Postgres, task runners, Free-plan ready)

Self-host [n8n](https://github.com/n8n-io/n8n), the workflow automation tool, on Railway in one click:
the n8n editor, external task runners for Code nodes (JavaScript **and** Python), and Postgres.

[![Deploy on Railway](https://railway.com/button.svg)](https://railway.com/deploy/n8n-postgres-task-runners)

> **Unofficial community template.** Not made, endorsed or supported by n8n GmbH.
> For problems with n8n itself, use the [upstream repository](https://github.com/n8n-io/n8n) or the n8n forum.

**Version:** n8n `3.7.6` (stable, Dec 2026), both images pinned by digest:

- `n8nio/n8n:3.7.6@sha256:159f0a34add1ebc16dfc788997f2c2d7efafc505527ce735564245520df7d7b4`
- `n8nio/runners:3.7.6@sha256:1f05131bfb134baeb44e393528e178e5d3e85457fa1b47312c089198035f0c44`
- `postgres:17.11@sha256:ff87138949ad9a46f32ff23bd6852b52ce024a13dffe9b4087be98292cdd3b4f`

## What you get

| Service | Image | Public | Storage |
|---|---|---|---|
| **n8n** | official, digest-pinned | Yes, HTTPS domain (port 8080) | none (everything is in Postgres) |
| **n8n Runners** | official `n8nio/runners`, same version | No (private network only) | none |
| **Postgres** | `postgres:17.11`, digest-pinned | No | volume at `/var/lib/postgresql` |

## Why this template

- **Task runners done right.** n8n 3.0 deprecated the "internal" runner mode. This template runs the
  recommended **external** mode: a separate `n8nio/runners` sidecar at the same version, so the Code node works in
  JavaScript and in Python (native Python runner). Tested with a workflow that runs both.
- **Pinned versions.** Both n8n images and Postgres are pinned by digest. A redeploy never pulls an untested release.
- **Works on Railway's Free plan.** Tested with every service limited to 0.5 GB RAM (3 services, 1 volume). The start
  command reads the container's memory limit and sizes Node's heap to 75% of it, so n8n doesn't crash with
  "JavaScript heap out of memory" on small plans. Without that, n8n crashed at 0.5 GB in our test.
- **Secrets generated at deploy.** `N8N_ENCRYPTION_KEY` (protects your saved credentials) and the runner auth token
  are random 48-character values. Postgres has a random password and is not exposed to the internet.
- **Webhooks work out of the box.** `WEBHOOK_URL`, `N8N_EDITOR_BASE_URL`, `N8N_PROTOCOL=https` and `N8N_PROXY_HOPS=1`
  are set for Railway's proxy, so webhook URLs show your real `https://` domain.
- **Tidy by default.** Telemetry is off, executions older than 14 days are pruned, and binary data is kept in Postgres
  (no volume needed on the n8n service).
- **No inputs.** Deploy, open the URL, create the owner account.

## After deploy

1. Wait until all 3 services are **Active** (about 2 minutes).
2. Open the public URL of the **n8n** service.
3. Create the owner account (first visit only). Pick a strong password.
4. Build workflows. Webhook URLs use your Railway domain automatically.

**Back up `N8N_ENCRYPTION_KEY`** (n8n service → Variables). If it is lost or changed, n8n can no longer decrypt your
saved credentials.

## Settings

Most settings are defaults in the start command: add the variable on the **n8n** service yourself
(Variables → New Variable) to change one, then redeploy.

| Variable | Default | Notes |
|---|---|---|
| `GENERIC_TIMEZONE` / `TZ` | `UTC` | Time zone for Schedule triggers, e.g. `Europe/Berlin`. Set both. |
| `EXECUTIONS_DATA_MAX_AGE` | `336` (hours = 14 days) | How long execution history is kept. `EXECUTIONS_DATA_PRUNE=false` keeps everything. |
| `N8N_DEFAULT_BINARY_DATA_MODE` | `database` | Where files from workflows are stored. |
| `N8N_DIAGNOSTICS_ENABLED` | `false` | n8n telemetry. |
| `NODE_OPTIONS` | auto (75% of RAM limit, under 1.6 GB) | Set it yourself to override, e.g. `--max-old-space-size=2048`. |
| `N8N_RUNNERS_MODE` | `external` | Leave as is. |
| `N8N_HOST`, `WEBHOOK_URL`, `N8N_EDITOR_BASE_URL` | your Railway domain | Created for you. Change them if you add a custom domain. |

**Custom domain:** add it on the n8n service (Settings → Networking), then set `N8N_HOST`, `WEBHOOK_URL` and
`N8N_EDITOR_BASE_URL` to it (with `https://` and a trailing `/` for the two URLs).

## Plans and cost

| Plan | Works? | Notes |
|---|---|---|
| **Free** (0.5 GB per service, 3 services, 1 volume) | Yes, tested | Fits exactly. Fine for personal workflows; heavy workflows may run out of memory. |
| **Trial** (1 GB per service) | Yes | |
| **Hobby / Pro** | Yes | Recommended for anything important or busy. |

Railway's metrics weren't readable from our test account, so memory use wasn't measured. What we know: all 3
services ran at a 0.5 GB limit each, including 40 workflow runs at the same time, with no crash. Cost depends on
your load; check the service's Metrics tab after a day.

Don't turn on Serverless (sleep) for n8n if you use Schedule or polling triggers: they only fire while n8n is awake.

## Updating n8n

Change the image on **both** n8n and n8n Runners to the same new version (Settings → Source → Image), n8n first.
The runner image must match the n8n version. Read the n8n release notes before a major version jump, and back up
Postgres first.

## Backups

Everything (workflows, credentials, execution history) is in Postgres. Use Railway's volume backups on the Postgres
service, or `pg_dump` over `railway connect Postgres`. Keep `N8N_ENCRYPTION_KEY` with the backup.

## Files in this repo

- `build-source-project.sh`: how the template's source project was built (Railway CLI).
- `start-command.txt`: the n8n service's start command.
- `docker-compose.yml`: the same setup for local testing.
- `TEST.md`: test log.

MIT licensed (this template's files only; n8n has its own
[Sustainable Use License](https://github.com/n8n-io/n8n/blob/master/LICENSE.md)).
