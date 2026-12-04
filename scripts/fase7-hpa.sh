#!/usr/bin/env bash
# Fase 7: carga de 4 minutos y registro de las replicas
source "$(dirname "$0")/comun.sh"
URL=$(alb_url)
rm -f "$EV"/f7-*

kubectl get hpa api -n $NS -w > "$EV/f7-hpa-watch.txt" &
WATCH=$!
trap 'kill $WATCH 2>/dev/null || true' EXIT

k6 run -e BASE_URL="$URL" load-test/carga.js 2>&1 | tee "$EV/f7-k6.txt"
echo "Esperando la bajada de replicas (4 min)..."
sleep 240
run f7-hpa-final.txt kubectl describe hpa api -n $NS
cat "$EV/f7-hpa-watch.txt"
