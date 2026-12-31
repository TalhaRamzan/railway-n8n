#!/bin/bash
# Build the n8n template-source project (n8n main + external task runners + Postgres) without deploying the app.
source /Users/macbookpro/Desktop/railway-templates/_publish/lib.sh
D=$SP/tpl-n8n; rm -rf $D; mkdir -p $D; cd $D
N8N_IMG='n8nio/n8n:3.7.9@sha256:99c1425f3661ec39acabcb81d0155957a928e4b56a484c29cf15272bb1153bdc'
RUN_IMG='n8nio/runners:3.7.9@sha256:50b59dc50e2c07326c24805b42aff73be3021e584ba6ada21412814f1a360d36'
sleep 31
railway init --name "${PROJECT_NAME:-n8n}" --workspace "talharamzan's Projects" --json 2>&1 | tail -1
add_pg

railway add -s n8n \
  -v "N8N_ENCRYPTION_KEY=\${{secret(48, $ALNUM)}}" \
  -v "N8N_RUNNERS_AUTH_TOKEN=\${{secret(48, $ALNUM)}}" \
  -v 'DB_POSTGRESDB_HOST=${{Postgres.RAILWAY_PRIVATE_DOMAIN}}' \
  -v 'DB_POSTGRESDB_PASSWORD=${{Postgres.POSTGRES_PASSWORD}}' \
  -v 'N8N_HOST=${{RAILWAY_PUBLIC_DOMAIN}}' \
  -v 'WEBHOOK_URL=https://${{RAILWAY_PUBLIC_DOMAIN}}/' \
  -v 'N8N_EDITOR_BASE_URL=https://${{RAILWAY_PUBLIC_DOMAIN}}/' --json 2>&1 | tail -1

railway add -s "n8n Runners" \
  -v 'N8N_RUNNERS_AUTH_TOKEN=${{n8n.N8N_RUNNERS_AUTH_TOKEN}}' \
  -v 'N8N_RUNNERS_TASK_BROKER_URI=http://${{n8n.RAILWAY_PRIVATE_DOMAIN}}:5679' --json 2>&1 | tail -1

python3 - "$N8N_IMG" "$RUN_IMG" > $SP/n8n-in.json <<'EOF'
import json,sys
n8n_img, run_img = sys.argv[1], sys.argv[2]
env = ('DB_TYPE=postgresdb DB_POSTGRESDB_DATABASE=${DB_POSTGRESDB_DATABASE:-postgres} DB_POSTGRESDB_USER=${DB_POSTGRESDB_USER:-postgres} '
       'N8N_PORT=${PORT:-5678} N8N_PROTOCOL=${N8N_PROTOCOL:-https} N8N_PROXY_HOPS=${N8N_PROXY_HOPS:-1} '
       'N8N_RUNNERS_MODE=${N8N_RUNNERS_MODE:-external} N8N_RUNNERS_BROKER_LISTEN_ADDRESS=${N8N_RUNNERS_BROKER_LISTEN_ADDRESS:-::} '
       'N8N_NATIVE_PYTHON_RUNNER=${N8N_NATIVE_PYTHON_RUNNER:-true} '
       'GENERIC_TIMEZONE=${GENERIC_TIMEZONE:-UTC} TZ=${TZ:-UTC} '
       'N8N_DIAGNOSTICS_ENABLED=${N8N_DIAGNOSTICS_ENABLED:-false} '
       'EXECUTIONS_DATA_PRUNE=${EXECUTIONS_DATA_PRUNE:-true} EXECUTIONS_DATA_MAX_AGE=${EXECUTIONS_DATA_MAX_AGE:-336} '
       'N8N_DEFAULT_BINARY_DATA_MODE=${N8N_DEFAULT_BINARY_DATA_MODE:-database}')
heap = ('L=$(cat /sys/fs/cgroup/memory.max 2>/dev/null || echo max); case $L in max|*[!0-9]*) ;; *) '
        'if [ $L -lt 1600000000 ] && [ -z ${NODE_OPTIONS:-} ]; then export NODE_OPTIONS=--max-old-space-size=$((L/1048576*75/100)); fi;; esac; ')
main = '/bin/sh -c "' + heap + 'export ' + env + '; exec /docker-entrypoint.sh"'
print(json.dumps({
  "main": {"source": {"image": n8n_img}, "startCommand": main, "healthcheckPath": "/healthz/readiness",
           "healthcheckTimeout": 300, "restartPolicyType": "ON_FAILURE", "restartPolicyMaxRetries": 10},
  "runners": {"source": {"image": run_img}, "restartPolicyType": "ALWAYS"}}))
EOF
upd "$(svc_id n8n)" "$(python3 -c "import json;print(json.dumps(json.load(open('$SP/n8n-in.json'))['main']))")"
upd "$(svc_id 'n8n Runners')" "$(python3 -c "import json;print(json.dumps(json.load(open('$SP/n8n-in.json'))['runners']))")"
railway domain -s n8n --port 8080 --json 2>&1 | grep domain
echo "PROJECT:$(proj_id)"
