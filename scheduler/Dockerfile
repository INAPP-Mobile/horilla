# Horilla scheduler companion for the Railway template.
#
# Background jobs (payroll runs, scheduled reports, backups,
# automations) run here, NOT in the web workers — upstream's
# production shape. Keep exactly one replica: the jobs are
# not idempotent, so a second copy means a second payslip
# run. HORILLA_SKIP_RELEASE_TASKS=1 stops this service racing
# the web service's migrate/collectstatic on boot.
#
# Same pinned upstream image as the web service
# (horilla/horilla-hr:2.6.4, digest-only FROM for the
# Railpack reason in the root Dockerfile). USER root for the
# root-owned /app/media volume, as on web. No public domain:
# this service binds no port.
FROM horilla/horilla-hr@sha256:c5a2c720c48d6968af7293025d8dd76bb5d611d42386a629f46fa953384e0d00

LABEL org.opencontainers.image.source="https://github.com/INAPP-Mobile/horilla"

ENV DEBUG=0 \
    HORILLA_ENV=production \
    DB_PORT=5432 \
    TIME_ZONE=UTC \
    HORILLA_SKIP_RELEASE_TASKS=1

COPY --chmod=755 entrypoint.sh /railway-entrypoint.sh

USER root
ENTRYPOINT ["/railway-entrypoint.sh"]
CMD ["python", "manage.py", "run_scheduler"]
