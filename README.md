# Horilla

Free and open-source HR software you host yourself: employees, recruitment, onboarding, attendance, leave, payroll, performance, assets, helpdesk and reports — one Django app with a PostgreSQL database and a dedicated background-jobs scheduler, deployed in one click with nothing to fill in.

[![Deploy on Railway](https://railway.app/button.svg)](https://railway.com/deploy/horilla-2?utm_campaign=horilla)

![Horilla employee list](assets/employees.webp)

*Screenshot: upstream Horilla project (fictional sample company, no real employee data).*

## Deploy and Host

Three services deploy together:

- **horilla** — the web app (upstream `horilla/horilla-hr:2.6.4`, digest-pinned), public domain attached, `/app/media` on a volume for uploads.
- **scheduler** — the same image running `manage.py run_scheduler`: payroll runs, scheduled reports, backups and automations. Exactly one replica, as upstream requires. No public domain.
- **postgres** — PostgreSQL 16 companion on a volume, private-network only.

Secrets are generated at deploy and the database is auto-wired over the private network, so the deploy form asks for nothing. `ALLOWED_HOSTS` and `CSRF_TRUSTED_ORIGINS` are derived from your Railway domain at boot — the two production settings that make naive Horilla deploys crash-loop or reject every form post. Static files are served by WhiteNoise; no nginx or Redis companion is needed (Redis is an optional cache upstream).

**First boot takes ~10 minutes.** The web container applies the full migration set and collects static files before it starts serving. That is expected, not a failure — the healthcheck (`/health/`) passes once it is ready.

## First run

1. Open your public URL and click **Initialize Database** on the sign-in page.
2. Enter `DB_INIT_PASSWORD` — read it from the **horilla** service's Variables tab in Railway (generated at deploy).
3. Create the first administrator account, then sign in and set up your company, departments and employees.

Optional after sign-in: configure SMTP under Settings (mail server settings live in the app, not in env vars) so payslips, leave approvals and scheduled reports can email people.

## Why Deploy

- **The whole HR stack, self-hosted** — employee records, recruitment pipeline, onboarding/offboarding, attendance and time tracking, leave balances and approvals, payroll with payslips, performance reviews, asset tracking, helpdesk tickets and exportable reports, without per-seat SaaS pricing or handing employee data to a third party.
- **Production-shaped, not a demo** — PostgreSQL instead of ephemeral SQLite, a separate scheduler service exactly as upstream's production compose runs it, generated secrets, and production security settings (secure cookies, proxy SSL header) on from the first boot.
- **Zero-field deploy** — no database URL, hostnames or secrets to invent; everything is generated or auto-wired, and the only value you ever read back is `DB_INIT_PASSWORD` for the first-run screen.
- **Yours to keep** — LGPL-2.1 upstream, pinned image digest, data in your own Postgres volume and media volume. Back both up together.

## Common Use Cases

- A small company replacing spreadsheets (or a per-seat HR SaaS) for employee records, leave and attendance.
- Running payroll and payslip generation in-house, with scheduled report emails from the scheduler service.
- Recruitment pipelines with candidate stages flowing into onboarding checklists.
- Multi-department approval flows for leave, attendance regularization and asset requests.

## Configuration

The deploy form asks for nothing. These variables exist on the services; the first four are generated/auto-wired, the rest are baked defaults you can override after deploy.

| Variable | Value | Notes |
|---|---|---|
| `SECRET_KEY` | generated | Django signing key on `horilla`; `scheduler` references the same value. Changing it invalidates all sessions. |
| `DB_INIT_PASSWORD` | generated | Gates the first-run Initialize Database screen. Read it from the `horilla` Variables tab. |
| `RAILWAY_HEALTHCHECK_TIMEOUT_SEC` | `1800` | First boot migrates for ~10 minutes; keep 1800 or the first deployment fails its healthcheck (Railway default is 300). |
| `PG_HOST` / `PG_PASSWORD` | auto-wired | Postgres companion host/password over the private network; the entrypoint composes `DATABASE_URL` from them. |
| `POSTGRES_PASSWORD` | generated | On the `postgres` service; referenced by both app services. |
| `ALLOWED_HOSTS` | derived | Set from your Railway domain at boot. Override (comma-separated) when you attach a custom domain. |
| `CSRF_TRUSTED_ORIGINS` | derived | `https://<your domain>` at boot. Override with your custom domain's https origin. |
| `TIME_ZONE` | `UTC` (baked) | Django time zone for attendance/payroll cutoffs. Set e.g. `America/Vancouver` to match your office. |
| `GUNICORN_WORKERS` | `2` (baked) | Web workers. Upstream auto-sizes up to 8, which OOMs small plans; raise only with more RAM. |
| `REDIS_URL` | unset | Optional Redis cache. Unset uses local-memory cache, which is fine at this scale. |
| `SECURE_SSL_REDIRECT` | unset | Leave unset behind Railway's TLS edge; the proxy SSL header is already trusted in production settings. |
| `DEBUG` / `HORILLA_ENV` | `0` / `production` (baked) | Do not enable DEBUG on a public deploy. |

SMTP, LDAP, Google Meet/Drive and WhatsApp integrations are configured inside the app's Settings after sign-in, not via env vars.

### Deployment Dependencies

- **Plan**: Hobby or above. Horilla is a large Django app — give the web service ~1–2 GB RAM; scheduler and Postgres are smaller.
- **Persistence**: `/app/media` volume on `horilla` (uploads) and on `scheduler` (job output such as backups), Postgres data volume on `postgres`. Note the two media volumes are separate (Railway volumes cannot be shared between services), so files the scheduler writes are not served by the web service.
- **Port**: gunicorn honors Railway's injected `$PORT`; no port configuration needed.
- **Healthcheck**: `/health/` (unauthenticated liveness). `/ready/` additionally proves database connectivity and reports scheduler status.
- **Replicas**: keep `scheduler` at exactly one replica — its jobs are not idempotent. The web service can scale, but start one replica first after upgrades so migrations finish before others boot.

Upstream: [horilla/horilla-hr](https://github.com/horilla/horilla-hr) · [docs.horilla.com](https://docs.horilla.com) · LGPL-2.1. This template wraps the official upstream image unmodified; the wrapper only wires Railway networking, secrets and volumes.
