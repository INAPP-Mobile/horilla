# Deploy and Host Horilla on Railway

[![Deploy on Railway](https://railway.app/button.svg)](https://railway.com/deploy/horilla-2?utm_campaign=horilla)

![Horilla employee list](https://raw.githubusercontent.com/INAPP-Mobile/horilla/main/assets/employees.webp)

Horilla is free and open-source HR software: employees, recruitment, onboarding, attendance, leave, payroll, performance, assets, helpdesk and reports in one app. This template deploys it production-shaped — PostgreSQL, a dedicated scheduler service, generated secrets — with a zero-field form.

What gets deployed:

- **horilla** — the web app (official upstream image, digest-pinned) with a public domain and a media volume
- **scheduler** — background jobs (payroll runs, scheduled reports, backups, automations), exactly one replica as upstream requires
- **postgres** — PostgreSQL 16 companion on a volume, private-network only

**First boot takes ~10 minutes** while migrations and static files are prepared on the empty database — expected, not a failure. Then open your URL, click **Initialize Database**, enter `DB_INIT_PASSWORD` from the horilla service's Variables tab, and create the first administrator.

## About Hosting

Horilla is a Django application backed by PostgreSQL. The web service serves the UI and REST API (WhiteNoise serves static files, so no nginx companion is needed; Redis is an optional cache and is not required). A separate scheduler service runs the same image with `manage.py run_scheduler`, mirroring upstream's production compose shape — background jobs never run inside web workers.

`ALLOWED_HOSTS` and `CSRF_TRUSTED_ORIGINS` are derived from your Railway domain at boot, the two production settings that make naive Horilla deploys crash-loop or reject every form post. Secrets (`SECRET_KEY`, `DB_INIT_PASSWORD`, Postgres password) are generated at deploy; the database connection is auto-wired over the private network.

| Setting | Value |
|---|---|
| Runtime | Django / gunicorn (upstream `horilla/horilla-hr:2.6.4`, digest-pinned) |
| Plan | Hobby or above; ~1–2 GB RAM for the web service |
| Port | Railway-injected `$PORT` (gunicorn honors it) |
| Persistence | `/app/media` volumes (web + scheduler), Postgres data volume |
| Healthcheck | `/health/` liveness; `/ready/` proves DB + scheduler |

## Why Deploy Horilla on Railway?

- **The whole HR stack, self-hosted** — employee records, recruitment, onboarding, attendance, leave, payroll with payslips, performance, assets, helpdesk and reports, without per-seat SaaS pricing or handing employee data to a third party.
- **Production-shaped, not a demo** — PostgreSQL instead of ephemeral SQLite, separate scheduler service, generated secrets, production security settings on from first boot.
- **Zero-field deploy** — nothing to invent or paste; the only value you read back is `DB_INIT_PASSWORD` for the first-run screen.
- **Yours to keep** — LGPL-2.1 upstream, pinned image, your data in your own volumes.

## Common Use Cases

- A small company replacing spreadsheets or a per-seat HR SaaS for employee records, leave and attendance
- In-house payroll and payslip generation, with scheduled report emails
- Recruitment pipelines flowing into onboarding checklists
- Department approval flows for leave, attendance and asset requests

## Dependencies for Horilla

Horilla needs PostgreSQL (included as a companion service) and its scheduler process for background jobs (included). SMTP, LDAP, Google Meet/Drive and WhatsApp integrations are optional and configured inside the app's Settings after sign-in — no env vars or external accounts are required to deploy.

| Variable | Value | Notes |
|---|---|---|
| `SECRET_KEY` | generated | Django signing key; scheduler shares it. Changing it invalidates sessions. |
| `DB_INIT_PASSWORD` | generated | Gates the first-run Initialize Database screen; read it from the horilla Variables tab. |
| `RAILWAY_HEALTHCHECK_TIMEOUT_SEC` | `1800` | First boot migrates for ~10 minutes; keep 1800 or the first deployment fails its healthcheck (Railway default is 300). |
| `PG_HOST` / `PG_PASSWORD` | auto-wired | Postgres companion over the private network; `DATABASE_URL` is composed at boot. |
| `ALLOWED_HOSTS` / `CSRF_TRUSTED_ORIGINS` | derived | From your Railway domain at boot; override for a custom domain. |
| `TIME_ZONE` | `UTC` | Baked default; set to your office time zone for attendance/payroll cutoffs. |
| `GUNICORN_WORKERS` | `2` | Baked default (upstream auto-sizes to 8 and OOMs small plans). |
| `REDIS_URL` | unset | Optional Redis cache; local-memory cache otherwise. |

### Deployment Dependencies

- Hobby plan or above; web service ~1–2 GB RAM, scheduler and Postgres smaller
- Keep `scheduler` at exactly one replica — its jobs are not idempotent
- The web and scheduler `/app/media` volumes are separate (Railway volumes cannot be shared), so scheduler-written files such as backups are not served by the web service
- Back up the Postgres volume and media volumes together

Upstream: [horilla/horilla-hr](https://github.com/horilla/horilla-hr) · [docs.horilla.com](https://docs.horilla.com) · LGPL-2.1. Screenshot: upstream project (fictional sample company).
