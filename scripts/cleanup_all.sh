#!/bin/bash

# Cleanup ALL Environments

set -e

echo "=========================================="
echo "⚠️  CLEANUP ALL ENVIRONMENTS ⚠️"
echo "=========================================="
echo

echo "This will delete:"
echo "  - All staging VMs and networks"
echo "  - All production VMs and networks"
echo "  - All inventory files"
echo

read -p "Type 'DELETE' to confirm: " CONFIRM

if [ "$CONFIRM" != "DELETE" ]; then
    echo "Cleanup cancelled."
    exit 0
fi

echo
echo "=========================================="
echo "Cleaning Staging Environment"
echo "=========================================="

# Staging cleanup
echo "Deleting staging VMs..."
yc compute instance delete staging-host01 2>/dev/null || echo "staging-host01 not found"
yc compute instance delete staging-host02 2>/dev/null || echo "staging-host02 not found"

sleep 15

echo "Deleting staging network..."
yc vpc subnet delete goapp-staging-subnet 2>/dev/null || echo "staging subnet not found"
yc vpc network delete goapp-staging-network 2>/dev/null || echo "staging network not found"

echo
echo "=========================================="
echo "Cleaning Production Environment"
echo "=========================================="

# Production cleanup
echo "Deleting production VMs..."
yc compute instance delete production-host01 2>/dev/null || echo "production-host01 not found"
yc compute instance delete production-host02 2>/dev/null || echo "production-host02 not found"

sleep 15

echo "Deleting production network..."
yc vpc subnet delete goapp-production-subnet 2>/dev/null || echo "production subnet not found"
yc vpc network delete goapp-production-network 2>/dev/null || echo "production network not found"

echo
echo "=========================================="
echo "Cleaning Local Files"
echo "=========================================="

rm -f inventory/staging/hosts.ini
rm -f inventory/production/hosts.ini

echo
echo "=========================================="
echo "Cleanup Complete!"
echo "=========================================="
echo
echo "All environments deleted."
echo