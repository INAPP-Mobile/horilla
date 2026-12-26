# Horilla — Railway wrapper (web service)
#
# Upstream: horilla/horilla-hr (LGPL-2.1), 1.5k+ GitHub stars.
# Free and open-source HR software: employees, recruitment,
# onboarding, attendance, leave, payroll, performance, assets,
# helpdesk and reports in one Django app.
#
# Pin: digest of upstream's official `horilla/horilla-hr:2.6.4`
# image. Digest-only FROM (no tag): Railpack fails to detect a
# Dockerfile whose FROM carries both a tag and a digest, so the
# digest-only form is required for redeploys to keep building
# (proven 2026-11-05, TimeTagger).
#
# Why this wrapper exists:
# - Gunicorn already honors Railway's injected $PORT
#   (docker/gunicorn.conf.py binds 0.0.0.0:$PORT) — never
#   hardcode PORT.
# - The entrypoint composes DATABASE_URL, ALLOWED_HOSTS and
#   CSRF_TRUSTED_ORIGINS in shell from single-ref variables
#   (PG_HOST / PG_PASSWORD, plus the live RAILWAY_PUBLIC_DOMAIN); composing several
#   ${{...}} refs inside one variable value is unreliable.
# - Upstream's own DB wait loop gives up after 30 seconds,
#   which a first-boot Postgres initdb can outlast; the wrapper
#   waits up to 5 minutes before handing over, so first boot
#   does not crash-loop.
# - USER root: Railway mounts the /app/media volume root-owned
#   and the upstream image runs as uid 1000, which would
#   crash-loop on EACCES writing uploads.
# - No nginx/Redis companions: WhiteNoise serves static files
#   from the web service, and Redis is an optional cache in
#   upstream code (REDIS_URL unset = local-memory cache).
#   Background jobs run in the separate `scheduler` service,
#   exactly as upstream's production compose shapes it.
# - First boot runs the full migration set + collectstatic
#   before gunicorn binds (several minutes on an empty
#   database) — that is expected, not a failure. The
#   healthcheck is the unauthenticated "/health/" liveness
#   probe; "/ready/" additionally proves DB + scheduler.
# - First run: open the public URL, click "Initialize
#   Database", and enter DB_INIT_PASSWORD from this service's
#   Variables tab (generated at deploy), then create the first
#   administrator. See README "First run".
#
# Memory: a large Django app. GUNICORN_WORKERS is baked to 2
# (upstream auto-sizes up to 8, which OOMs small plans).
# Hobby plan or above; give the web service ~1-2 GB.

# horilla/horilla-hr:2.6.4
FROM horilla/horilla-hr@sha256:c5a2c720c48d6968af7293025d8dd76bb5d611d42386a629f46fa953384e0d00

LABEL org.opencontainers.image.source="https://github.com/INAPP-Mobile/horilla"

# Baked defaults (literals would land on the deploy form as
# required fields; only ${{...}} expressions carry into
# template defaults).
ENV DEBUG=0 \
    HORILLA_ENV=production \
    DB_PORT=5432 \
    GUNICORN_WORKERS=2 \
    TIME_ZONE=UTC

COPY --chmod=755 entrypoint.sh /railway-entrypoint.sh

USER root
EXPOSE 8000
ENTRYPOINT ["/railway-entrypoint.sh"]
CMD ["gunicorn", "horilla.wsgi:application", "--config", "docker/gunicorn.conf.py"]
