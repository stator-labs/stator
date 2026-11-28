terraform {
  required_version = "~> 1.13"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.73"
    }
  }

  # Bucket comes from `-backend-config=bucket=...` so the account ID is never in code.
  # The key keeps the folder's first name (00-ground-rules): the state was not moved on rename.
  backend "s3" {
    key          = "00-ground-rules/terraform.tfstate"
    region       = "us-west-2"
    encrypt      = true
    use_lockfile = true
  }
}

provider "aws" {
  region = "us-west-2"

  # The org tag policy (stator-required-tags) fails the plan when a resource lacks a required tag.
  tag_policy_compliance = "error"

  default_tags {
    tags = {
      project   = "stator"
      lab       = "00"
      stack     = "lab00"
      ephemeral = "false"
    }
  }
}
