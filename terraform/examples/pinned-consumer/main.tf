terraform {
  required_version = ">= 1.9, < 2"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "= 6.75.0"
    }
  }
}
provider "aws" {
  region              = "us-east-2"
  allowed_account_ids = [var.account_id]
}
variable "admin_cidr" {
  type    = string
  default = "10.85.1.0/24"
}
module "network" {
  source     = "git::https://github.com/truthofsource/aws-terraform-network-guardrails.git//terraform/modules/network?ref=509932a85c3f4cf33f342b61830bfa25714c069e"
  vpc_cidr   = "10.85.0.0/16"
  subnets    = { us-east-2a = "10.85.1.0/24", us-east-2b = "10.85.2.0/24" }
  admin_cidr = var.admin_cidr
  tags       = { Owner = "CloudEngineering", Project = "terraform-network-guardrails", Environment = "sandbox" }
}
output "vpc_id" { value = module.network.vpc_id }
output "subnet_ids" { value = module.network.subnet_ids }
output "security_group_id" { value = module.network.security_group_id }

variable "account_id" {
  description = "AWS account authorized for this lab."
  type        = string
  validation {
    condition     = can(regex("^[0-9]{12}$", var.account_id))
    error_message = "Enter the 12-digit lab account ID."
  }
}
