locals {
  project_name = var.project_name
  common_tags = {
    Project     = var.project_name
    Environment = var.environment
    Owner       = var.owner
  }
}

module "vpc" {
  source       = "./modules/vpc"
  vpc_name     = var.vpc_name
  project_name = local.project_name
  tags         = local.common_tags
}

# Latest Ubuntu 24.04 LTS AMI in eu-central-1
# Canonical owner ID varies, commonly 099720109477 for Ubuntu images
# We keep it explicit for safety.
data "aws_ami" "ubuntu" {
  most_recent = true

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  owners = ["099720109477"]
}

resource "aws_key_pair" "this" {
  key_name   = "${local.project_name}-key"
  public_key = file(var.ssh_key_public_path)

  tags = local.common_tags
}

resource "aws_security_group" "ssh" {
  name        = "${local.project_name}-ssh-sg"
  description = "Allow SSH and app traffic"
  vpc_id      = module.vpc.vpc_id

  # SSH from your IP only
  ingress {
    description = "SSH from my IP"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.allowed_ssh_cidr]
  }

  # HTTP (80/tcp) from anywhere
  ingress {
    description = "HTTP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # HTTPS (443/tcp) from anywhere
  ingress {
    description = "HTTPS"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # WireGuard server port (51820/udp)
  ingress {
    description = "WireGuard server"
    from_port   = 51820
    to_port     = 51820
    protocol    = "udp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # WireGuard client port (21820/udp)
  ingress {
    description = "WireGuard client"
    from_port   = 21820
    to_port     = 21820
    protocol    = "udp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, {
    Name = "${local.project_name}-ssh-sg"
  })
}

resource "aws_instance" "this" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.instance_type
  subnet_id              = module.vpc.public_subnet_ids[0]
  vpc_security_group_ids = [aws_security_group.ssh.id]
  key_name               = aws_key_pair.this.key_name

  tags = merge(local.common_tags, {
    Name = "${local.project_name}-instance"
  })
}

output "instance_public_ip" {
  description = "Public IP of the EC2 instance"
  value       = aws_instance.this.public_ip
}
