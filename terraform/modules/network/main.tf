variable "vpc_cidr" {
  type = string
  validation {
    condition     = can(cidrnetmask(var.vpc_cidr)) && endswith(var.vpc_cidr, "/16") && try(cidrhost(var.vpc_cidr, 0) == split("/", var.vpc_cidr)[0], false)
    error_message = "Use a canonical IPv4 /16 network for this example."
  }
}
variable "subnets" {
  description = "Two distinct /24 networks keyed by availability zone."
  type        = map(string)
}
variable "tags" {
  type = map(string)
  validation {
    condition     = alltrue([for k in ["Project", "Owner", "Environment"] : try(trimspace(var.tags[k]) != "", false)])
    error_message = "Set Owner, Project and Environment."
  }
}
variable "admin_cidr" { type = string }
resource "aws_vpc" "this" {
  cidr_block = var.vpc_cidr
  tags       = var.tags
  lifecycle {
    precondition {
      condition     = length(var.subnets) == 2 && length(distinct(values(var.subnets))) == 2 && alltrue([for cidr in values(var.subnets) : contains([for i in range(256) : cidrsubnet(var.vpc_cidr, 8, i)], cidr)])
      error_message = "Supply two distinct, aligned /24s inside the selected /16 in two AZs."
    }
  }
}
resource "aws_subnet" "private" {
  for_each                = var.subnets
  vpc_id                  = aws_vpc.this.id
  availability_zone       = each.key
  cidr_block              = each.value
  map_public_ip_on_launch = false
  tags                    = var.tags
}
resource "aws_security_group" "admin" {
  name_prefix = "module-guardrails-"
  description = "Administrative access for the network example"
  vpc_id      = aws_vpc.this.id
  tags        = var.tags
}
resource "aws_vpc_security_group_ingress_rule" "ssh" {
  security_group_id = aws_security_group.admin.id
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
  cidr_ipv4         = var.admin_cidr
  tags              = var.tags
}
output "vpc_id" { value = aws_vpc.this.id }
output "subnet_ids" { value = { for az, subnet in aws_subnet.private : az => subnet.id } }
output "security_group_id" { value = aws_security_group.admin.id }
