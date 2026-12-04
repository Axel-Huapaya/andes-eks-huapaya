#!/usr/bin/env bash
# Crea todo desde cero: infraestructura, imagenes y aplicacion
source "$(dirname "$0")/comun.sh"
inicio=$(date +%s)

terraform -chdir=infra init -input=false
terraform -chdir=infra plan -out=tfplan -input=false
terraform -chdir=infra show -no-color tfplan > "$EV/f1-terraform-plan.txt"
terraform -chdir=infra apply -input=false tfplan

aws eks update-kubeconfig --region $REGION --name $CLUSTER

aws ecr get-login-password --region $REGION | docker login --username AWS --password-stdin "$(registry)"
publicar api v1.0.0
publicar frontend v1.0.0

kubectl apply -f k8s/00-namespace.yaml
# La clave se genera al azar y vive solo en el cluster (nunca en Git)
kubectl -n $NS get secret db-secret >/dev/null 2>&1 || \
  kubectl -n $NS create secret generic db-secret \
    --from-literal=username=andes --from-literal=password="$(openssl rand -hex 24)"

kubectl -n kube-system rollout status deployment/aws-load-balancer-controller --timeout=180s
kubectl kustomize k8s | sed "s|image: andes-|image: $(registry)/andes-|" | kubectl apply -f -

kubectl -n $NS rollout status statefulset/db --timeout=300s
kubectl -n $NS rollout status deployment/api --timeout=300s
kubectl -n $NS rollout status deployment/frontend --timeout=300s

echo "Esperando el ALB..."
until [ "$(alb_url)" != "http://" ] && curl -sf "$(alb_url)/api/products" >/dev/null; do sleep 10; done

echo "Tienda: $(alb_url)"
echo "Variable AWS_ROLE_ARN para GitHub: $(terraform -chdir=infra output -raw github_role_arn)"
echo "Tiempo total: $(( ($(date +%s) - inicio) / 60 )) minutos" | tee "$EV/tiempo-creacion.txt"
