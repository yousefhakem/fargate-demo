terraform {
  required_version = ">= 1.9"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  # State is local to start with. Phase 6 of the runbook moves it to S3.
}

provider "aws" {
  region = var.region

  # Every resource gets these tags, so you can find (and cost-track)
  # everything this project created.
  default_tags {
    tags = {
      Project   = var.project
      ManagedBy = "terraform"
    }
  }
}
