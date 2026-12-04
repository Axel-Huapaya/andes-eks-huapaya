#!/usr/bin/env bash
# Demostraciones para las preguntas 2 y 3
source "$(dirname "$0")/comun.sh"
URL=$(alb_url)
rm -f "$EV"/p2-* "$EV"/p3-*
ruta=/spec/template/spec/containers/0/resources
recursos='{.items[0].spec.containers[0].resources}{"\n"}'

estado() {
  kubectl -n $NS rollout status deployment/api --timeout=400s
  sleep 90
  run p2-hpa.txt kubectl -n $NS get pods -l app=api -o jsonpath="$recursos"
  run p2-hpa.txt kubectl -n $NS get hpa api
}

echo "## A: sin requests.cpu, pero con limits.cpu" | tee -a "$EV/p2-hpa.txt"
kubectl -n $NS patch deployment api --type=json -p="[{\"op\":\"remove\",\"path\":\"$ruta/requests/cpu\"}]"
estado
echo "## B: sin requests.cpu ni limits.cpu" | tee -a "$EV/p2-hpa.txt"
kubectl -n $NS patch deployment api --type=json -p="[{\"op\":\"remove\",\"path\":\"$ruta/limits/cpu\"}]"
estado
run p2-hpa.txt kubectl -n $NS describe hpa api
echo "## Restaurando" | tee -a "$EV/p2-hpa.txt"
kubectl -n $NS patch deployment api --type=json -p="[{\"op\":\"add\",\"path\":\"$ruta/requests/cpu\",\"value\":\"100m\"},{\"op\":\"add\",\"path\":\"$ruta/limits/cpu\",\"value\":\"500m\"}]"
kubectl -n $NS rollout status deployment/api --timeout=400s

run p3-borrar-db.txt curl -s "$URL/api/products"
run p3-borrar-db.txt kubectl -n $NS delete pod db-0
sleep 5
run p3-borrar-db.txt kubectl -n $NS rollout status statefulset/db --timeout=300s
run p3-borrar-db.txt kubectl -n $NS get pod db-0
run p3-borrar-db.txt kubectl -n $NS get pvc,pv
sleep 15
run p3-borrar-db.txt curl -s "$URL/api/products"
