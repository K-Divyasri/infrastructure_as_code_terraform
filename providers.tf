terraform {
  required_version = ">= 1.10"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }

  # ---------------------------------------------------------------------------
  # Remote state (commented out on purpose)
  #
  # By default this project uses LOCAL state — terraform.tfstate is written to
  # this folder. That is the simplest way to try the project: clone, init,
  # apply. The downside is the state lives on one machine and isn't safe for a
  # team.
  #
  # When you're ready to upgrade, store state in S3. Modern Terraform (1.10+)
  # supports native S3 state locking via `use_lockfile`, so you no longer need
  # a separate DynamoDB table — that's the legacy approach and you should skip
  # it. Create the backend bucket first, then uncomment and `terraform init
  # -migrate-state`.
  #
  # backend "s3" {
  #   bucket       = "my-terraform-state-bucket"
  #   key          = "data-lake/terraform.tfstate"
  #   region       = "us-east-1"
  #   encrypt      = true
  #   use_lockfile = true   # native S3 locking — no DynamoDB table required
  # }
  # ---------------------------------------------------------------------------
}

provider "aws" {
  region = var.aws_region

  # Tags applied to every taggable resource the provider creates, on top of
  # the per-resource tags the modules set. Defined once, here, in the root.
  default_tags {
    tags = local.common_tags
  }
}
