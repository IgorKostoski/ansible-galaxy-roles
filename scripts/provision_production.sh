#!/bin/bash

# Yandex Cloud Production Environment Provisioning Script
# Uses shared network with staging but different subnet

set -e

echo "=========================================="
echo "Production Environment - Infrastructure Setup"
echo "=========================================="
echo

# Configuration - SHARED NETWORK WITH STAGING
ENVIRONMENT="production"
NETWORK_NAME="goapp-staging-network"  # Reuse staging network
SUBNET_NAME="goapp-production-subnet"  # Different subnet
SUBNET_RANGE="10.128.1.0/24"  # Different IP range
ZONE="ru-central1-a"
SSH_KEY_PATH="~/.ssh/id_ed25519.pub"

# VM Configuration
VM1_NAME="production-host01"
VM1_HOSTNAME="production-host01"
VM2_NAME="production-host02"
VM2_HOSTNAME="production-host02"
IMAGE_FAMILY="ubuntu-2204-lts"
IMAGE_FOLDER="standard-images"
USERNAME="igor"

# Production resources
VM_MEMORY="2GB"
VM_CORES=2

echo "Environment: PRODUCTION"
echo "Network: $NETWORK_NAME (shared with staging)"
echo "Subnet: $SUBNET_RANGE (production-only)"
echo "VMs: 2 CPUs, 2GB RAM, 20GB disk"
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
echo "Step 1: Using Existing Network"
echo "=========================================="

if yc vpc network get "$NETWORK_NAME" &> /dev/null; then
    echo "✓ Network $NETWORK_NAME exists (shared with staging)"
else
    echo "ERROR: Network $NETWORK_NAME not found!"
    echo "Please run staging provision first."
    exit 1
fi

echo

echo "=========================================="
echo "Step 2: Creating Production Subnet"
echo "=========================================="

if yc vpc subnet get "$SUBNET_NAME" &> /dev/null; then
    echo "Subnet $SUBNET_NAME already exists"
else
    echo "Creating production subnet $SUBNET_NAME..."
    yc vpc subnet create \
        --name "$SUBNET_NAME" \
        --zone "$ZONE" \
        --network-name "$NETWORK_NAME" \
        --range "$SUBNET_RANGE"
    echo "✓ Production subnet created"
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
        --create-boot-disk image-folder-id="$IMAGE_FOLDER",image-family="$IMAGE_FAMILY",size=20 \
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
echo "✓ Production VMs created successfully!"
echo
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Production Environment:"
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

INVENTORY_DIR="inventory/production"
mkdir -p "$INVENTORY_DIR"

cat > "$INVENTORY_DIR/hosts.ini" <<INVENTORY
# Ansible Inventory - PRODUCTION Environment
# Generated: $(date)

[production]
production-host01 ansible_host=$VM1_IP
production-host02 ansible_host=$VM2_IP

[production:vars]
ansible_user=$USERNAME
ansible_ssh_private_key_file=~/.ssh/id_ed25519
ansible_python_interpreter=/usr/bin/python3
ansible_ssh_common_args='-o StrictHostKeyChecking=no'
environment=production
INVENTORY

echo "✓ Production inventory created: $INVENTORY_DIR/hosts.ini"
echo

echo "=========================================="
echo "Step 6: Waiting for VMs to be Ready"
echo "=========================================="

echo "Waiting for SSH access..."
sleep 30

for i in {1..10}; do
    echo -n "Connection attempt $i/10... "
    if ssh -o StrictHostKeyChecking=no -o ConnectTimeout=5 -i ~/.ssh/id_ed25519 $USERNAME@$VM1_IP "echo 'connected'" &> /dev/null; then
        echo "✓ production-host01 accessible"
        break
    else
        echo "waiting..."
        sleep 10
    fi
done

echo

echo "=========================================="
echo "Done! Production Environment Ready"
echo "=========================================="
echo
echo "Network Architecture:"
echo "  Shared Network: $NETWORK_NAME"
echo "  Staging Subnet: 10.128.0.0/24"
echo "  Production Subnet: 10.128.1.0/24"
echo
echo "Next steps:"
echo "1. Test connectivity:"
echo "   ansible -i inventory/production/hosts.ini production -m ping"
echo
echo "2. Deploy to production:"
echo "   ansible-playbook -i inventory/production/hosts.ini playbook.yml"
echo