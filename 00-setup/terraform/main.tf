# Lab server for the Kubernetes labs: one EC2 instance running k3s, Docker and Helm.
#   terraform init      # download the AWS provider
#   terraform plan      # show what will be created
#   terraform apply     # create it
#   terraform destroy   # delete everything (at the end of the course)

terraform {
  required_version = ">= 1.5"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = var.region
}

# ---------- Inputs ----------
variable "region" {
  # us-east-2 (Ohio): some free-plan accounts have an SCP (guardrail) that blocks us-east-1
  description = "AWS region"
  type        = string
  default     = "us-east-2"
}

variable "instance_type" {
  description = "m7i-flex.large = 2 vCPU / 8 GB (free-plan eligible). Use t3.small if it isn't offered."
  type        = string
  default     = "m7i-flex.large"
}

variable "my_ip" {
  description = "Your PC's public IP in CIDR form, e.g. 203.0.113.25/32. Only this IP can reach the server."
  type        = string
}

variable "public_key_path" {
  description = "Path to the SSH PUBLIC key (.pub) you generated on your PC"
  type        = string
  default     = "k8s-lab.pub"
}

# ---------- Lookups ----------
# Latest Amazon Linux 2023 image, published by AWS in SSM Parameter Store
data "aws_ssm_parameter" "al2023" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

data "aws_vpc" "default" {
  default = true
}

# ---------- SSH key ----------
resource "aws_key_pair" "lab" {
  key_name   = "k8s-lab"
  public_key = file(var.public_key_path)
}

# ---------- Firewall (security group) ----------
resource "aws_security_group" "lab" {
  name        = "k8s-lab"
  description = "k8s lab: SSH, HTTP and NodePorts from my IP only"
  vpc_id      = data.aws_vpc.default.id
  tags        = { Name = "k8s-lab" }
}

resource "aws_vpc_security_group_ingress_rule" "ssh" {
  security_group_id = aws_security_group.lab.id
  description       = "SSH"
  cidr_ipv4         = var.my_ip
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
}

resource "aws_vpc_security_group_ingress_rule" "http" {
  security_group_id = aws_security_group.lab.id
  description       = "HTTP (Traefik ingress)"
  cidr_ipv4         = var.my_ip
  ip_protocol       = "tcp"
  from_port         = 80
  to_port           = 80
}

resource "aws_vpc_security_group_ingress_rule" "nodeports" {
  security_group_id = aws_security_group.lab.id
  description       = "Kubernetes NodePort range"
  cidr_ipv4         = var.my_ip
  ip_protocol       = "tcp"
  from_port         = 30000
  to_port           = 32767
}

resource "aws_vpc_security_group_egress_rule" "all_out" {
  security_group_id = aws_security_group.lab.id
  description       = "Allow all outbound (package downloads, image pulls)"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

# ---------- The server ----------
resource "aws_instance" "lab" {
  ami                    = data.aws_ssm_parameter.al2023.value
  instance_type          = var.instance_type
  key_name               = aws_key_pair.lab.key_name
  vpc_security_group_ids = [aws_security_group.lab.id]

  root_block_device {
    volume_size = 20
    volume_type = "gp3"
  }

  metadata_options {
    http_tokens = "required" # IMDSv2 only (security best practice)
  }

  # Runs once, as root, on first boot. Progress log on the server: /var/log/cloud-init-output.log
  user_data = <<-EOT
    #!/bin/bash
    set -euxo pipefail

    dnf install -y docker git
    systemctl enable --now docker
    usermod -aG docker ec2-user

    curl -sfL https://get.k3s.io | sh -s - --write-kubeconfig-mode 644
    mkdir -p /home/ec2-user/.kube
    cp /etc/rancher/k3s/k3s.yaml /home/ec2-user/.kube/config
    chown -R ec2-user:ec2-user /home/ec2-user/.kube

    cat >> /home/ec2-user/.bashrc <<'EOF'
    export KUBECONFIG=~/.kube/config
    alias k=kubectl
    source <(kubectl completion bash); complete -o default -F __start_kubectl k
    EOF

    curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash

    touch /home/ec2-user/SETUP_DONE
  EOT

  tags = { Name = "k8s-lab" }
}

# ---------- Outputs ----------
output "instance_id" {
  value = aws_instance.lab.id
}

output "public_ip" {
  description = "Changes every time the instance is stopped and started"
  value       = aws_instance.lab.public_ip
}

output "ssh_command" {
  value = "ssh -i $env:USERPROFILE\\.ssh\\k8s-lab ec2-user@${aws_instance.lab.public_ip}"
}
