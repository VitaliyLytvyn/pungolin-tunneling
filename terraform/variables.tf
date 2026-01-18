variable "project_name" {
  description = "Project name prefix for tagging and resource naming"
  type        = string
  default     = "pangolin-try"
}

variable "environment" {
  description = "Deployment environment (e.g. dev, stage, prod)"
  type        = string
  default     = "dev"
}

variable "owner" {
  description = "Owner of this infrastructure (for tagging)"
  type        = string
  default     = "unknown"
}

variable "vpc_name" {
  description = "Name for the VPC"
  type        = string
  default     = "pangolin-try-vpc"
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.micro"
}

variable "ssh_key_public_path" {
  description = "Path to the SSH public key file to use for the EC2 key pair"
  type        = string
  default     = "../ssh-keys/id_rsa.pub"
}

variable "allowed_ssh_cidr" {
  description = "CIDR block allowed to access via SSH"
  type        = string
}
