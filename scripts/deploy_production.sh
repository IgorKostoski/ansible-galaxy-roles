#!/bin/bash

# Deploy to Production Environment

set -e

echo "=========================================="
echo "⚠️  PRODUCTION DEPLOYMENT ⚠️"
echo "=========================================="
echo

INVENTORY="inventory/production/hosts.ini"

# Check if inventory exists
if [ ! -f "$INVENTORY" ]; then
    echo "ERROR: Production inventory not found!"
    echo "Please run: ./scripts/provision_production.sh first"
    exit 1
fi

# Safety confirmation
echo "You are about to deploy to PRODUCTION!"
read -p "Are you sure? Type 'YES' to continue: " CONFIRM

if [ "$CONFIRM" != "YES" ]; then
    echo "Production deployment cancelled."
    exit 0
fi

echo
echo "Using inventory: $INVENTORY"
echo

# Run playbook
ansible-playbook -i "$INVENTORY" playbook.yml "$@"

echo
echo "=========================================="
echo "Production Deployment Complete!"
echo "=========================================="
echo
echo "Test your production application:"
echo "  curl http://\$(grep production-host01 $INVENTORY | awk '{print \$2}' | cut -d= -f2):8080/health"
echo