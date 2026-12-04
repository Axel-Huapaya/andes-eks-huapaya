#!/usr/bin/env bash
# Destruye todo y verifica que no queden recursos
source "$(dirname "$0")/comun.sh"
rm -f "$EV"/f9-destroy.txt "$EV"/f9-limpieza.txt

# Primero lo que crearon los controladores (ALB y EBS); si no, quedan huerfanos
if aws eks update-kubeconfig --region $REGION --name $CLUSTER 2>/dev/null; then
  kubectl delete ingress andes -n $NS --ignore-not-found --timeout=300s
  kubectl delete namespace $NS --ignore-not-found --timeout=300s
  sleep 60
fi

terraform -chdir=infra destroy -auto-approve 2>&1 | tee "$EV/f9-destroy.txt"

for g in $(aws logs describe-log-groups --region $REGION --query "logGroups[?contains(logGroupName, '$CLUSTER')].logGroupName" --output text); do
  MSYS_NO_PATHCONV=1 aws logs delete-log-group --region $REGION --log-group-name "$g"
done

echo "Todas las listas deben salir vacias:"
run f9-limpieza.txt aws eks list-clusters --region $REGION
run f9-limpieza.txt aws elbv2 describe-load-balancers --region $REGION --query 'LoadBalancers[].LoadBalancerName'
run f9-limpieza.txt aws ec2 describe-nat-gateways --region $REGION --filter Name=state,Values=pending,available --query 'NatGateways[].NatGatewayId'
run f9-limpieza.txt aws ec2 describe-volumes --region $REGION --query 'Volumes[].VolumeId'
run f9-limpieza.txt aws ec2 describe-addresses --region $REGION --query 'Addresses[].PublicIp'
