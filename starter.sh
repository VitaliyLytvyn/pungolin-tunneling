#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SSH_DIR="${PROJECT_ROOT}/ssh-keys"
TERRAFORM_DIR="${PROJECT_ROOT}/terraform"
ANSIBLE_DIR="${PROJECT_ROOT}/ansible"

# 1. Generate SSH key pair if ssh-keys dir is empty
if [ ! -d "${SSH_DIR}" ]; then
  mkdir -p "${SSH_DIR}"
fi

if [ -z "$(ls -A "${SSH_DIR}" 2>/dev/null)" ]; then
  echo "[starter] ssh-keys directory is empty, generating new key pair (id_rsa)..."
  ssh-keygen -t rsa -b 4096 -f "${SSH_DIR}/id_rsa" -N "" -C "pangolin-try-key" >/dev/null
else
  echo "[starter] ssh-keys directory is not empty, skipping key generation."
fi

# 2. Run Terraform
cd "${TERRAFORM_DIR}"

if ! command -v terraform >/dev/null 2>&1; then
  echo "[starter] ERROR: terraform command not found. Please install Terraform and re-run."
  exit 1
fi

# Derive current public IP to restrict SSH
MY_IP=$(curl -s http://checkip.amazonaws.com || true)
if [ -z "${MY_IP}" ]; then
  echo "[starter] WARNING: Could not detect public IP automatically. Using 0.0.0.0/0 for allowed_ssh_cidr."
  ALLOWED_SSH_CIDR="0.0.0.0/0"
else
  ALLOWED_SSH_CIDR="${MY_IP}/32"
fi

echo "[starter] Running terraform init..."
terraform init -input=false

echo "[starter] Running terraform apply..."
terraform apply -auto-approve -input=false -var "allowed_ssh_cidr=${ALLOWED_SSH_CIDR}" || {
  echo "[starter] ERROR: terraform apply failed" >&2
  exit 1
}

INSTANCE_IP=$(terraform output -raw instance_public_ip || true)
if [ -z "${INSTANCE_IP}" ]; then
  echo "[starter] ERROR: Failed to get instance_public_ip from Terraform outputs" >&2
  exit 1
fi

echo "[starter] Terraform created instance with public IP: ${INSTANCE_IP}"

# 3. Run Ansible playbook using Terraform output IP
cd "${ANSIBLE_DIR}"

if ! command -v ansible-playbook >/dev/null 2>&1; then
  echo "[starter] ERROR: ansible-playbook command not found. Please install Ansible and re-run."
  exit 1
fi

# Create inventory file with the instance IP
echo "[starter] Writing inventory with EC2 IP..."
cat > inventory.ini <<EOF
[ec2]
${INSTANCE_IP}
EOF

echo "[starter] Running ansible-playbook..."
ANSIBLE_HOST_KEY_CHECKING=False ansible-playbook -i inventory.ini playbook.yml

echo "[starter] Done. EC2 instance is configured and some.sh has been executed."
