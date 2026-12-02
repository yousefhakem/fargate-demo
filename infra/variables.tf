variable "region" {
  description = "AWS region. Must match AWS_REGION in .github/workflows/deploy.yml."
  type        = string
  default     = "us-east-1"
}

variable "project" {
  description = "Name prefix for every resource. Must match PROJECT in the workflow."
  type        = string
  default     = "fargate-demo"
}

variable "github_repo" {
  description = "GitHub repo allowed to deploy, as owner/name. Set in terraform.tfvars."
  type        = string
}

variable "github_sub_prefix" {
  description = <<-EOT
    Optional. The start of the OIDC "sub" claim GitHub sends for this repo.
    Newer repos use an immutable form that includes numeric IDs, for example
    "repo:owner@12345/name@67890". Get it with:
      gh api repos/OWNER/REPO/actions/oidc/customization/sub --jq .sub_claim_prefix
    Leave empty for the classic "repo:owner/name" form.
  EOT
  type        = string
  default     = ""
}

variable "container_port" {
  description = "Port the app listens on inside the container (PORT in the Dockerfile)."
  type        = number
  default     = 3000
}

variable "image_tag" {
  description = "Image tag for the first deployment. After that the pipeline deploys commit-SHA tags."
  type        = string
  default     = "bootstrap"
}

variable "alert_email" {
  description = "Optional: email address that receives CloudWatch alarm notifications."
  type        = string
  default     = ""
}
