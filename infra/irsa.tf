# Proveedor OIDC del cluster (IRSA): cada controlador recibe su propio rol
resource "aws_iam_openid_connect_provider" "eks" {
  url            = aws_eks_cluster.this.identity[0].oidc[0].issuer
  client_id_list = ["sts.amazonaws.com"]
}

locals {
  oidc_host = replace(aws_eks_cluster.this.identity[0].oidc[0].issuer, "https://", "")
  irsa_accounts = {
    lbc        = "system:serviceaccount:kube-system:aws-load-balancer-controller"
    ebs        = "system:serviceaccount:kube-system:ebs-csi-controller-sa"
    cloudwatch = "system:serviceaccount:amazon-cloudwatch:cloudwatch-agent"
  }
}

data "aws_iam_policy_document" "irsa_trust" {
  for_each = local.irsa_accounts
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]
    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.eks.arn]
    }
    condition {
      test     = "StringEquals"
      variable = "${local.oidc_host}:sub"
      values   = [each.value]
    }
    condition {
      test     = "StringEquals"
      variable = "${local.oidc_host}:aud"
      values   = ["sts.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "irsa" {
  for_each           = local.irsa_accounts
  name               = "${local.name}-${each.key}"
  assume_role_policy = data.aws_iam_policy_document.irsa_trust[each.key].json
}

# Politica oficial del AWS Load Balancer Controller
resource "aws_iam_role_policy" "lbc" {
  name   = "lbc"
  role   = aws_iam_role.irsa["lbc"].id
  policy = file("${path.module}/policies/lbc.json")
}

resource "aws_iam_role_policy_attachment" "ebs" {
  role       = aws_iam_role.irsa["ebs"].name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonEBSCSIDriverPolicy"
}

resource "aws_iam_role_policy_attachment" "cloudwatch" {
  role       = aws_iam_role.irsa["cloudwatch"].name
  policy_arn = "arn:aws:iam::aws:policy/CloudWatchAgentServerPolicy"
}
