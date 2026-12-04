resource "aws_eks_addon" "base" {
  for_each                    = toset(["vpc-cni", "kube-proxy", "coredns"])
  cluster_name                = aws_eks_cluster.this.name
  addon_name                  = each.value
  resolve_conflicts_on_create = "OVERWRITE"
  depends_on                  = [aws_eks_node_group.this]
}

resource "aws_eks_addon" "ebs_csi" {
  cluster_name             = aws_eks_cluster.this.name
  addon_name               = "aws-ebs-csi-driver"
  service_account_role_arn = aws_iam_role.irsa["ebs"].arn
  depends_on               = [aws_eks_node_group.this, aws_iam_role_policy_attachment.ebs]
}

# Container Insights y logs de contenedores en CloudWatch
resource "aws_eks_addon" "cloudwatch" {
  cluster_name             = aws_eks_cluster.this.name
  addon_name               = "amazon-cloudwatch-observability"
  service_account_role_arn = aws_iam_role.irsa["cloudwatch"].arn
  depends_on               = [aws_eks_node_group.this, aws_iam_role_policy_attachment.cloudwatch]
}

resource "helm_release" "metrics_server" {
  name       = "metrics-server"
  namespace  = "kube-system"
  repository = "https://kubernetes-sigs.github.io/metrics-server"
  chart      = "metrics-server"
  version    = "3.14.0"
  depends_on = [aws_eks_addon.base]
}

resource "helm_release" "lbc" {
  name       = "aws-load-balancer-controller"
  namespace  = "kube-system"
  repository = "https://aws.github.io/eks-charts"
  chart      = "aws-load-balancer-controller"
  version    = "3.7.0"

  values = [yamlencode({
    clusterName                 = aws_eks_cluster.this.name
    region                      = var.region
    vpcId                       = aws_vpc.this.id
    enableServiceMutatorWebhook = false
    serviceAccount = {
      create      = true
      name        = "aws-load-balancer-controller"
      annotations = { "eks.amazonaws.com/role-arn" = aws_iam_role.irsa["lbc"].arn }
    }
  })]

  depends_on = [
    aws_eks_addon.base,
    helm_release.metrics_server,
    aws_iam_role_policy.lbc,
    aws_nat_gateway.this,
    aws_route_table_association.public,
    aws_route_table_association.private,
  ]
}
