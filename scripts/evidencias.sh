#!/usr/bin/env bash
# Fases 1 a 6 (salidas de texto; las capturas de consola se toman a mano)
source "$(dirname "$0")/comun.sh"
URL=$(alb_url)
rm -f "$EV"/f2-* "$EV"/f3-* "$EV"/f4-* "$EV"/f5-* "$EV"/f6-*

run f2-nodos.txt kubectl get nodes -o wide
run f3-complementos.txt kubectl get pods -n kube-system
run f3-complementos.txt kubectl top nodes
for r in andes-api andes-frontend; do
  run f4-ecr.txt aws ecr describe-images --region $REGION --repository-name $r --query 'imageDetails[].{tags:imageTags,scan:imageScanStatus.status}' --output table
done
run f5-get-all.txt kubectl get all,pvc,configmap,secret -n $NS
run f5-crear-listar.txt curl -s -X POST "$URL/api/products" -H 'Content-Type: application/json' -d '{"name":"Chullo de alpaca","price":45.5}'
run f5-crear-listar.txt curl -s "$URL/api/products"
run f5-crear-listar.txt kubectl -n $NS exec db-0 -- psql -U andes -d andes -c 'SELECT * FROM products;'
run f6-ingress.txt kubectl describe ingress -n $NS
echo "Abre en el navegador y captura: $URL"
