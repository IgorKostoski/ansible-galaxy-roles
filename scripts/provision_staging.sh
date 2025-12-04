#!/bin/bash

# Yandex Cloud Staging Environment Provisioning Script

set -e

echo "=========================================="
echo "Staging Environment - Infrastructure Setup"
echo "=========================================="
echo

# Configuration
ENVIRONMENT="staging"
NETWORK_NAME="goapp-staging-network"
SUBNET_NAME="goapp-staging-subnet"
SUBNET_RANGE="10.128.0.0/24"
ZONE="ru-central1-a"
SSH_KEY_PATH="~/.ssh/id_ed25519.pub"

# VM Configuration
VM1_NAME="staging-host01"
VM1_HOSTNAME="staging-host01"
VM2_NAME="staging-host02"
VM2_HOSTNAME="staging-host02"
IMAGE_FAMILY="ubuntu-2204-lts"
IMAGE_FOLDER="standard-images"
USERNAME="igor"

# Staging resources (smaller)
VM_MEMORY="2GB"
VM_CORES=2

echo "Environment: STAGING"
echo "Network: $NETWORK_NAME"
echo "VMs: 2 CPUs, 2GB RAM (cost-effective for testing)"
echo

echo "Checking for yc CLI..."
if ! command -v yc &> /dev/null; then
    echo "ERROR: yc CLI not installed!"
    exit 1
fi
echo "✓ yc CLI installed"
echo

# Check SSH key
SSH_KEY_FULL_PATH="${SSH_KEY_PATH/#\~/$HOME}"
if [ ! -f "$SSH_KEY_FULL_PATH" ]; then
    echo "ERROR: SSH key not found at: $SSH_KEY_FULL_PATH"
    exit 1
fi

echo "=========================================="
echo "Step 1: Creating Network"
echo "=========================================="

if yc vpc network get "$NETWORK_NAME" &> /dev/null; then
    echo "Network $NETWORK_NAME already exists"
else
    echo "Creating network $NETWORK_NAME..."
    yc vpc network create --name "$NETWORK_NAME" --description "Staging network"
    echo "✓ Network created"
fi

echo

echo "=========================================="
echo "Step 2: Creating Subnet"
echo "=========================================="

if yc vpc subnet get "$SUBNET_NAME" &> /dev/null; then
    echo "Subnet $SUBNET_NAME already exists"
else
    echo "Creating subnet $SUBNET_NAME..."
    yc vpc subnet create \
        --name "$SUBNET_NAME" \
        --zone "$ZONE" \
        --network-name "$NETWORK_NAME" \
        --range "$SUBNET_RANGE"
    echo "✓ Subnet created"
fi

echo

echo "=========================================="
echo "Step 3: Creating Virtual Machines"
echo "=========================================="

SSH_PUB_KEY=$(cat "$SSH_KEY_FULL_PATH")

create_vm() {
    local VM_NAME=$1
    local VM_HOSTNAME=$2
    
    if yc compute instance get "$VM_NAME" &> /dev/null; then
        echo "VM $VM_NAME already exists"
        return 0
    fi
    
    echo "Creating VM: $VM_NAME ($VM_HOSTNAME)..."
    
    cat > /tmp/user-data-${VM_NAME}.yaml <<USERDATA
#cloud-config
users:
  - name: ${USERNAME}
    groups: sudo
    shell: /bin/bash
    sudo: ['ALL=(ALL) NOPASSWD:ALL']
    ssh-authorized-keys:
      - ${SSH_PUB_KEY}
USERDATA
    
    yc compute instance create \
        --name "$VM_NAME" \
        --hostname "$VM_HOSTNAME" \
        --zone "$ZONE" \
        --network-interface subnet-name="$SUBNET_NAME",nat-ip-version=ipv4 \
        --create-boot-disk image-folder-id="$IMAGE_FOLDER",image-family="$IMAGE_FAMILY",size=10 \
        --memory "$VM_MEMORY" \
        --cores "$VM_CORES" \
        --metadata-from-file user-data=/tmp/user-data-${VM_NAME}.yaml
    
    rm -f /tmp/user-data-${VM_NAME}.yaml
    echo "✓ VM $VM_NAME created"
}

create_vm "$VM1_NAME" "$VM1_HOSTNAME"
echo
create_vm "$VM2_NAME" "$VM2_HOSTNAME"

echo
echo "=========================================="
echo "Step 4: Getting IP Addresses"
echo "=========================================="

sleep 10

echo "Getting VM information..."
VM1_IP=$(yc compute instance get "$VM1_NAME" --format json | grep -A 1 '"one_to_one_nat"' | grep '"address"' | head -1 | awk '{print $2}' | tr -d '",')
VM2_IP=$(yc compute instance get "$VM2_NAME" --format json | grep -A 1 '"one_to_one_nat"' | grep '"address"' | head -1 | awk '{print $2}' | tr -d '",')

echo
echo "✓ Staging VMs created successfully!"
echo
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Staging Environment:"
echo "VM 1: $VM1_NAME"
echo "  IP: $VM1_IP"
echo
echo "VM 2: $VM2_NAME"
echo "  IP: $VM2_IP"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo

echo "=========================================="
echo "Step 5: Creating Inventory File"
echo "=========================================="

INVENTORY_DIR="inventory/staging"
mkdir -p "$INVENTORY_DIR"

cat > "$INVENTORY_DIR/hosts.ini" <<INVENTORY
# Ansible Inventory - STAGING Environment
# Generated: $(date)

[staging]
staging-host01 ansible_host=$VM1_IP
staging-host02 ansible_host=$VM2_IP

[staging:vars]
ansible_user=$USERNAME
ansible_ssh_private_key_file=~/.ssh/id_ed25519
ansible_python_interpreter=/usr/bin/python3
ansible_ssh_common_args='-o StrictHostKeyChecking=no'
environment=staging
INVENTORY

echo "✓ Staging inventory created: $INVENTORY_DIR/hosts.ini"
echo

echo "=========================================="
echo "Step 6: Waiting for VMs to be Ready"
echo "=========================================="

echo "Waiting for SSH access..."
sleep 30

for i in {1..10}; do
    echo -n "Connection attempt $i/10... "
    if ssh -o StrictHostKeyChecking=no -o ConnectTimeout=5 -i ~/.ssh/id_ed25519 $USERNAME@$VM1_IP "echo 'connected'" &> /dev/null; then
        echo "✓ staging-host01 accessible"
        break
    else
        echo "waiting..."
        sleep 10
    fi
done

echo

echo "=========================================="
echo "Done! Staging Environment Ready"
echo "=========================================="
echo
echo "Next steps:"
echo "1. Test connectivity:"
echo "   ansible -i inventory/staging/hosts.ini staging -m ping"
echo
echo "2. Deploy to staging:"
echo "   ansible-playbook -i inventory/staging/hosts.ini playbook.yml"
echo