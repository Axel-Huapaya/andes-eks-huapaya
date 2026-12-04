#!/usr/bin/env bash
# Fase 8: v1.1.0 sin cortes, v1.2.0 rota, diagnostico y rollback
source "$(dirname "$0")/comun.sh"
URL=$(alb_url)
rm -f "$EV"/f8-*

aws ecr get-login-password --region $REGION | docker login --username AWS --password-stdin "$(registry)"
publicar api v1.1.0

while true; do
  curl -s -m 5 -o "$EV/.ultima.json" -w "$(date +%T) %{http_code} " "$URL/api/products" || true
  grep -o '"version":"[^"]*"' "$EV/.ultima.json" || echo
  sleep 0.5
done > "$EV/f8-curl-bucle.txt" &
LOOP=$!
trap 'kill $LOOP 2>/dev/null || true' EXIT
sleep 5

kubectl -n $NS set image deployment/api api="$(registry)/andes-api:v1.1.0"
kubectl -n $NS annotate deployment/api kubernetes.io/change-cause="v1.1.0" --overwrite
run f8-rollout.txt kubectl -n $NS rollout status deployment/api --timeout=400s
sleep 40
kill $LOOP

total=$(wc -l < "$EV/f8-curl-bucle.txt")
fallos=$(awk '$2 != 200' "$EV/f8-curl-bucle.txt" | wc -l)
echo "peticiones=$total  distintas_de_200=$fallos" | tee "$EV/f8-curl-resumen.txt"

# v1.2.0: la etiqueta no existe a proposito
kubectl -n $NS set image deployment/api api="$(registry)/andes-api:v1.2.0"
kubectl -n $NS annotate deployment/api kubernetes.io/change-cause="v1.2.0 rota" --overwrite
run f8-fallo.txt kubectl -n $NS rollout status deployment/api --timeout=60s || true
run f8-fallo.txt kubectl -n $NS get pods -l app=api
POD=$(kubectl -n $NS get pods -l app=api --no-headers | awk '/ImagePull|ErrImage/ {print $1; exit}')
run f8-fallo.txt kubectl -n $NS describe pod "$POD"
run f8-fallo.txt kubectl -n $NS logs "$POD" || true
run f8-fallo.txt curl -s -o /dev/null -w 'API durante el fallo: %{http_code}\n' "$URL/api/products"

run f8-rollback.txt kubectl -n $NS rollout undo deployment/api
run f8-rollback.txt kubectl -n $NS rollout status deployment/api --timeout=400s
run f8-rollback.txt kubectl -n $NS rollout history deployment/api
