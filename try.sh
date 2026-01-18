#!/usr/bin/env bash
set -euo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SSH_DIR="${PROJECT_ROOT}/ssh-keys"
TERRAFORM_DIR="${PROJECT_ROOT}/terraform"
ANSIBLE_DIR="${PROJECT_ROOT}/ansible"

echo $PROJECT_ROOT
echo $SSH_DIR
echo $TERRAFORM_DIR
echo $ANSIBLE_DIR
