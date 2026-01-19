#!/usr/bin/env bash
set -euo pipefail

check_commands() {
	local missing=()

	for cmd in "$@"; do
		if ! command -v "$cmd" >/dev/null 2>&1; then
			missing+=("$cmd")
		fi
	done

	if [ "${#missing[@]}" -ne 0 ]; then
		echo "[starter] ERROR: Missing required commands: ${missing[*]}" >&2
		echo "[starter] Please install the missing tools and re-run this script." >&2
		exit 1
	fi
}

resolve_allowed_ssh_cidr() {
	local my_ip allowed

	my_ip=$(curl -s http://checkip.amazonaws.com || true)
	if [ -z "${my_ip}" ]; then
		echo "[starter] WARNING: Could not detect public IP automatically. Using 0.0.0.0/0 for allowed_ssh_cidr." >&2
		allowed="0.0.0.0/0"
	else
		allowed="${my_ip}/32"
	fi

	printf '%s
' "${allowed}"
}

run() {
	PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
	SSH_DIR="${PROJECT_ROOT}/ssh-keys"
	TERRAFORM_DIR="${PROJECT_ROOT}/terraform"
	ANSIBLE_DIR="${PROJECT_ROOT}/ansible"

	# 0. Check required software is installed before proceeding
	check_commands terraform ansible-playbook ssh-keygen curl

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

	ALLOWED_SSH_CIDR=$(resolve_allowed_ssh_cidr)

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

	# Create Ansible inventory file with the instance IP
	cd "${ANSIBLE_DIR}"
	echo "[starter] Writing inventory with EC2 IP..."
	cat >inventory.ini <<EOF
[ec2]
${INSTANCE_IP}
EOF

	echo "[starter] Done. EC2 instance is configured and some.sh has been executed."
}

plan() {
	PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
	TERRAFORM_DIR="${PROJECT_ROOT}/terraform"

	# Check only what we need for planning
	check_commands terraform curl

	cd "${TERRAFORM_DIR}"

	ALLOWED_SSH_CIDR=$(resolve_allowed_ssh_cidr)

	echo "[starter] Running terraform init (plan)..."
	terraform init -input=false

	echo "[starter] Running terraform plan..."
	terraform plan -input=false -var "allowed_ssh_cidr=${ALLOWED_SSH_CIDR}"
}

destroy() {
	PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
	TERRAFORM_DIR="${PROJECT_ROOT}/terraform"

	check_commands terraform curl

	cd "${TERRAFORM_DIR}"

	ALLOWED_SSH_CIDR=$(resolve_allowed_ssh_cidr)

	echo "[starter] Running terraform init (destroy)..."
	terraform init -input=false

	echo "[starter] Running terraform destroy..."
	terraform destroy -auto-approve -input=false -var "allowed_ssh_cidr=${ALLOWED_SSH_CIDR}"
}

pangolin() {
	PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
	ANSIBLE_DIR="${PROJECT_ROOT}/ansible"

	check_commands ansible-playbook

	cd "${ANSIBLE_DIR}"

	if [ ! -f "inventory.ini" ]; then
		echo "[starter] ERROR: ansible/inventory.ini not found. Run the base playbook first to provision the instance and inventory." >&2
		exit 1
	fi

	echo "[starter] Running pangolin Ansible playbook..."
	ANSIBLE_HOST_KEY_CHECKING=False ansible-playbook -i inventory.ini pangolin.yml
}

docker_install() {
	PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
	ANSIBLE_DIR="${PROJECT_ROOT}/ansible"

	check_commands ansible-playbook

	cd "${ANSIBLE_DIR}"

	if [ ! -f "inventory.ini" ]; then
		echo "[starter] ERROR: ansible/inventory.ini not found. Run the base playbook first to provision the instance and inventory." >&2
		exit 1
	fi

	echo "[starter] Running Docker-manual Ansible playbook..."
	ANSIBLE_HOST_KEY_CHECKING=False ansible-playbook -i inventory.ini playbook.yml
}

case "${1-}" in
run)
	run
	;;
plan)
	plan
	;;
destroy)
	destroy
	;;
pangolin)
	pangolin
	;;
docker)
	docker_install
	;;
*)
	echo "Unknown parameter: ${1-}"
	exit 1
	;;
esac
