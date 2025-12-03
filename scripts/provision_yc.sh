#!/bin/bash

# Yandex Cloud VM Provisioning Script
# Creates infrastructure for Go application deployment

set -e

echo "=========================================="
echo "Yandex Cloud Infrastructure Setup"
echo "=========================================="
echo

# Configuration
NETWORK_NAME="goapp-network"
SUBNET_NAME="goapp-subnet"
SUBNET_RANGE="10.128.0.0/24"
ZONE="ru-central1-a"
SSH_KEY_PATH="~/.ssh/id_ed25519.pub"

# VM Configuration
VM1_NAME="goapp-host01"
VM1_HOSTNAME="host01"
VM2_NAME="goapp-host02"
VM2_HOSTNAME="host02"
IMAGE_FAMILY="ubuntu-2204-lts"
IMAGE_FOLDER="standard-images"
USERNAME="igor"

echo "Checking for yc CLI..."
if ! command -v yc &> /dev/null; then
    echo "ERROR: yc CLI not installed!"
    echo "Install it: https://cloud.yandex.ru/docs/cli/quickstart"
    exit 1
fi

echo "✓ yc CLI installed"
echo

# Check if SSH key exists
SSH_KEY_FULL_PATH="${SSH_KEY_PATH/#\~/$HOME}"
if [ ! -f "$SSH_KEY_FULL_PATH" ]; then
    echo "WARNING: SSH key not found at: $SSH_KEY_FULL_PATH"
    echo "Creating new SSH key..."
    ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519 -N ""
    echo "✓ SSH key created"
fi

echo "=========================================="
echo "Step 1: Creating Network"
echo "=========================================="

# Check if network exists
if yc vpc network get "$NETWORK_NAME" &> /dev/null; then
    echo "Network $NETWORK_NAME already exists"
else
    echo "Creating network $NETWORK_NAME..."
    yc vpc network create --name "$NETWORK_NAME" --description "Network for Go application"
    echo "✓ Network created"
fi

echo

echo "=========================================="
echo "Step 2: Creating Subnet"
echo "=========================================="

# Check if subnet exists
if yc vpc subnet get "$SUBNET_NAME" &> /dev/null; then
    echo "Subnet $SUBNET_NAME already exists"
else
    echo "Creating subnet $SUBNET_NAME..."
    yc vpc subnet create \
        --name "$SUBNET_NAME" \
        --zone "$ZONE" \
        --network-name "$NETWORK_NAME" \
        --range "$SUBNET_RANGE" \
        --description "Subnet for Go application"
    echo "✓ Subnet created"
fi

echo

echo "=========================================="
echo "Step 3: Creating Virtual Machines"
echo "=========================================="

# Read SSH public key
SSH_PUB_KEY=$(cat "$SSH_KEY_FULL_PATH")

# Function to create VM
create_vm() {
    local VM_NAME=$1
    local VM_HOSTNAME=$2
    
    if yc compute instance get "$VM_NAME" &> /dev/null; then
        echo "VM $VM_NAME already exists"
        return 0
    fi
    
    echo "Creating VM: $VM_NAME ($VM_HOSTNAME)..."
    
    # Create user-data file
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
        --memory 2GB \
        --cores 2 \
        --metadata-from-file user-data=/tmp/user-data-${VM_NAME}.yaml
    
    # Cleanup temp file
    rm -f /tmp/user-data-${VM_NAME}.yaml
    
    echo "✓ VM $VM_NAME created"
}

# Create VMs
create_vm "$VM1_NAME" "$VM1_HOSTNAME"
echo
create_vm "$VM2_NAME" "$VM2_HOSTNAME"

echo
echo "=========================================="
echo "Step 4: Getting IP Addresses"
echo "=========================================="

sleep 10  # Wait for VMs to fully initialize

echo "Getting VM information..."
VM1_IP=$(yc compute instance get "$VM1_NAME" --format json | grep -A 1 '"one_to_one_nat"' | grep '"address"' | head -1 | awk '{print $2}' | tr -d '",')
VM2_IP=$(yc compute instance get "$VM2_NAME" --format json | grep -A 1 '"one_to_one_nat"' | grep '"address"' | head -1 | awk '{print $2}' | tr -d '",')

echo
echo "✓ VMs created successfully!"
echo
echo "Created VM Information:"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "VM 1: $VM1_NAME ($VM1_HOSTNAME)"
echo "  IP: $VM1_IP"
echo
echo "VM 2: $VM2_NAME ($VM2_HOSTNAME)"
echo "  IP: $VM2_IP"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo

echo "=========================================="
echo "Step 5: Creating Inventory File"
echo "=========================================="

INVENTORY_DIR="inventory"
mkdir -p "$INVENTORY_DIR"

# Create inventory file
cat > "$INVENTORY_DIR/hosts.ini" <<INVENTORY
# Ansible Inventory for Yandex Cloud VMs
# Generated: $(date)

[goapp_servers]
host01 ansible_host=$VM1_IP
host02 ansible_host=$VM2_IP

[primary]
host01 ansible_host=$VM1_IP

[secondary]
host02 ansible_host=$VM2_IP

[all:vars]
ansible_user=$USERNAME
ansible_ssh_private_key_file=~/.ssh/id_ed25519
ansible_python_interpreter=/usr/bin/python3
ansible_ssh_common_args='-o StrictHostKeyChecking=no'
INVENTORY

echo "✓ Inventory file created: $INVENTORY_DIR/hosts.ini"
echo

# Create YAML inventory
cat > "$INVENTORY_DIR/hosts.yml" <<YAMLINV
---
all:
  children:
    goapp_servers:
      hosts:
        host01:
          ansible_host: $VM1_IP
        host02:
          ansible_host: $VM2_IP
      vars:
        ansible_user: $USERNAME
        ansible_ssh_private_key_file: ~/.ssh/id_ed25519
        ansible_python_interpreter: /usr/bin/python3
        ansible_ssh_common_args: '-o StrictHostKeyChecking=no'
    
    primary:
      hosts:
        host01:
          ansible_host: $VM1_IP
    
    secondary:
      hosts:
        host02:
          ansible_host: $VM2_IP
YAMLINV

echo "✓ YAML inventory file created: $INVENTORY_DIR/hosts.yml"
echo

echo "=========================================="
echo "Step 6: Waiting for VMs to be Ready"
echo "=========================================="

echo "Waiting for SSH access (may take 1-2 minutes)..."
sleep 30

for i in {1..10}; do
    echo -n "Connection attempt $i/10... "
    if ssh -o StrictHostKeyChecking=no -o ConnectTimeout=5 -i ~/.ssh/id_ed25519 $USERNAME@$VM1_IP "echo 'connected'" &> /dev/null; then
        echo "✓ host01 accessible"
        break
    else
        echo "waiting..."
        sleep 10
    fi
done

echo

echo "=========================================="
echo "Done! Infrastructure Created"
echo "=========================================="
echo
echo "Next steps:"
echo "1. Test connectivity:"
echo "   ansible -i inventory/hosts.ini all -m ping"
echo
echo "2. Run playbook:"
echo "   ansible-playbook -i inventory/hosts.ini playbook.yml"
echo
echo "To delete infrastructure use:"
echo "   ./scripts/cleanup_yc.sh"
echo