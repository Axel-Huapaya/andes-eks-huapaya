resource "aws_ecr_repository" "app" {
  for_each             = toset(["andes-api", "andes-frontend"])
  name                 = each.value
  image_tag_mutability = "IMMUTABLE"
  force_delete         = true

  image_scanning_configuration {
    scan_on_push = true
  }
}
