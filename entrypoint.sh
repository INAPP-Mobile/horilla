#!/bin/sh
# Horilla Railway entrypoint (shared by web and scheduler).
#
# 1. Compose DATABASE_URL from the auto-wired Postgres
#    companion references (PG_HOST / PG_PASSWORD). The
#    companion is private-network only. DB_HOST is exported
#    separately because upstream's entrypoint wait loop reads
#    DB_HOST:DB_PORT, not DATABASE_URL.
# 2. Derive ALLOWED_HOSTS / CSRF_TRUSTED_ORIGINS from the live
#    Railway public domain unless the deployer set them
#    explicitly (custom domain). Production settings refuse
#    ALLOWED_HOSTS=* and require the https scheme in CSRF
#    origins — the two settings that make naive deploys
#    crash-loop or fail every form post.
# 3. Wait up to 5 minutes for Postgres: upstream's own wait
#    loop gives up after 30s, which a first-boot initdb can
#    outlast when all template services start together.
# 4. Hand over to upstream's entrypoint (migrate +
#    collectstatic on web; skipped on scheduler via
#    HORILLA_SKIP_RELEASE_TASKS=1) with the service CMD.
set -u

export DB_HOST="${PG_HOST:-postgres}"
export DATABASE_URL="postgres://horilla:${PG_PASSWORD}@${DB_HOST}:5432/horilla"

if [ -z "${ALLOWED_HOSTS:-}" ] && [ -n "${RAILWAY_PUBLIC_DOMAIN:-}" ]; then
  # healthcheck.railway.app is the Host Railway's healthcheck
  # probe sends; without it Django answers the probe 400
  # DisallowedHost and the deployment never becomes healthy.
  export ALLOWED_HOSTS="${RAILWAY_PUBLIC_DOMAIN},healthcheck.railway.app,localhost,127.0.0.1"
fi
if [ -z "${CSRF_TRUSTED_ORIGINS:-}" ] && [ -n "${RAILWAY_PUBLIC_DOMAIN:-}" ]; then
  export CSRF_TRUSTED_ORIGINS="https://${RAILWAY_PUBLIC_DOMAIN}"
fi
# Scheduler has no public domain; production validation still
# needs a non-* ALLOWED_HOSTS. It serves no HTTP, so a
# placeholder host is safe there.
export ALLOWED_HOSTS="${ALLOWED_HOSTS:-localhost}"
export CSRF_TRUSTED_ORIGINS="${CSRF_TRUSTED_ORIGINS:-https://localhost}"

python - <<'PY'
import socket, sys, time
host, port = __import__("os").environ["DB_HOST"], 5432
deadline = time.time() + 300
while True:
    try:
        with socket.create_connection((host, port), timeout=3):
            break
    except OSError:
        if time.time() > deadline:
            print(f"PostgreSQL at {host}:{port} still unreachable after 300s", file=sys.stderr)
            sys.exit(1)
        time.sleep(2)
print(f"PostgreSQL at {host}:{port} is reachable")
PY

exec /entrypoint.sh "$@"
