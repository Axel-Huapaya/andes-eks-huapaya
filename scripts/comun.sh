# Variables compartidas por los scripts
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
REGION=us-east-2
CLUSTER=andes-eks-huapaya
NS=andes-prod
EV=docs/evidencias
mkdir -p "$EV"

registry() { echo "$(aws sts get-caller-identity --query Account --output text).dkr.ecr.$REGION.amazonaws.com"; }
alb_url() { echo "http://$(kubectl -n $NS get ingress andes -o jsonpath='{.status.loadBalancer.ingress[0].hostname}')"; }
# run <archivo> <comando...>: muestra la salida y la guarda como evidencia
run() { local f="$EV/$1"; shift; { echo "\$ $*"; "$@"; echo; } 2>&1 | tee -a "$f"; }
publicar() { # publicar <api|frontend> <tag>
  local img; img="$(registry)/andes-$1:$2"
  if aws ecr describe-images --region $REGION --repository-name "andes-$1" --image-ids imageTag="$2" >/dev/null 2>&1; then
    echo "$img ya existe"; return
  fi
  docker build --platform linux/amd64 --provenance=false --build-arg APP_VERSION="$2" -t "$img" "apps/$1"
  docker push "$img"
}

export HELM_REPOSITORY_CONFIG="$PWD/.helm/repositories.yaml"
export HELM_REPOSITORY_CACHE="$PWD/.helm/cache"
