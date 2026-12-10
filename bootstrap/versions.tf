terraform {
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.70, < 7.0"
    }
  }

  # Bootstrap runs once with local state, because it creates the bucket that every other
  # stack stores its state in. See the README for moving this state into the bucket afterwards.
}

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project   = var.name_prefix
      Stack     = "bootstrap"
      ManagedBy = "terraform"
    }
  }
}
