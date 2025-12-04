#!/bin/bash

# Yandex Cloud Infrastructure Cleanup Script
# Removes all created resources

set -e

echo "=========================================="
echo "Yandex Cloud Infrastructure Cleanup"
echo "=========================================="
echo

# Configuration
NETWORK_NAME="goapp-network"
SUBNET_NAME="goapp-subnet"
VM1_NAME="goapp-host01"
VM2_NAME="goapp-host02"

echo "WARNING: This will delete all created resources!"
echo "Resources to be deleted:"
echo "  - VM: $VM1_NAME"
echo "  - VM: $VM2_NAME"
echo "  - Subnet: $SUBNET_NAME"
echo "  - Network: $NETWORK_NAME"
echo

read -p "Continue? (yes/no): " CONFIRM

if [ "$CONFIRM" != "yes" ]; then
    echo "Cancelled."
    exit 0
fi

echo
echo "=========================================="
echo "Step 1: Deleting Virtual Machines"
echo "=========================================="

delete_vm() {
    local VM_NAME=$1
    
    if yc compute instance get "$VM_NAME" &> /dev/null; then
        echo "Deleting VM: $VM_NAME..."
        yc compute instance delete "$VM_NAME" --async
        echo "✓ VM $VM_NAME deleted"
    else
        echo "VM $VM_NAME not found (skipping)"
    fi
}

delete_vm "$VM1_NAME"
delete_vm "$VM2_NAME"

echo "Waiting for VM deletion to complete..."
sleep 15

echo
echo "=========================================="
echo "Step 2: Deleting Subnet"
echo "=========================================="

if yc vpc subnet get "$SUBNET_NAME" &> /dev/null; then
    echo "Deleting subnet: $SUBNET_NAME..."
    yc vpc subnet delete "$SUBNET_NAME"
    echo "✓ Subnet deleted"
else
    echo "Subnet $SUBNET_NAME not found (skipping)"
fi

echo
echo "=========================================="
echo "Step 3: Deleting Network"
echo "=========================================="

if yc vpc network get "$NETWORK_NAME" &> /dev/null; then
    echo "Deleting network: $NETWORK_NAME..."
    yc vpc network delete "$NETWORK_NAME"
    echo "✓ Network deleted"
else
    echo "Network $NETWORK_NAME not found (skipping)"
fi

echo
echo "=========================================="
echo "Step 4: Cleaning Local Files"
echo "=========================================="

if [ -d "inventory" ]; then
    echo "Deleting inventory files..."
    rm -f inventory/hosts.ini inventory/hosts.yml
    echo "✓ Inventory files deleted"
fi

echo
echo "=========================================="
echo "Cleanup Complete!"
echo "=========================================="
echo
echo "All Yandex Cloud resources have been deleted."
echo
