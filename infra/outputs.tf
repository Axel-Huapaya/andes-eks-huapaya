output "cluster_name" {
  value = aws_eks_cluster.this.name
}
output "region" {
  value = var.region
}
output "vpc_id" {
  value = aws_vpc.this.id
}
output "ecr_registry" {
  value = split("/", aws_ecr_repository.app["andes-api"].repository_url)[0]
}
output "github_role_arn" {
  value = aws_iam_role.github.arn
}
