variable "region" {
  type    = string
  default = "us-east-2"
}

variable "apellido" {
  type    = string
  default = "huapaya"
}

variable "alumno" {
  description = "Etiqueta Alumno (apellido-nombre)"
  type        = string
  default     = "huapaya-axel"
}

variable "vpc_cidr" {
  type    = string
  default = "10.0.0.0/16"
}

variable "kubernetes_version" {
  description = "Version de EKS en soporte estandar"
  type        = string
  default     = "1.36"
}

variable "instance_type" {
  type    = string
  default = "c7i-flex.large"
  validation {
    condition     = contains(["c7i-flex.large", "t3.small"], var.instance_type)
    error_message = "Solo se permite c7i-flex.large o t3.small."
  }
}

variable "budget_email" {
  type = string
}

variable "github_owner" {
  type = string
}

variable "github_repo" {
  type    = string
  default = "andes-eks-huapaya"
}

variable "github_owner_id" {
  description = "ID numerico del usuario de GitHub"
  type        = string
}

variable "github_repo_id" {
  description = "ID numerico del repositorio"
  type        = string
}
