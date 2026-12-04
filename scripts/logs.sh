#!/usr/bin/env bash
# Fase 9: logs de la API en CloudWatch
source "$(dirname "$0")/comun.sh"
export MSYS_NO_PATHCONV=1 # Git Bash: no convertir /aws/... en rutas de Windows
rm -f "$EV/f9-logs.txt"
run f9-logs.txt aws logs filter-log-events --region $REGION \
  --log-group-name "/aws/containerinsights/$CLUSTER/application" \
  --filter-pattern '"/api/products"' --max-items 10 \
  --query 'events[].message' --output text
