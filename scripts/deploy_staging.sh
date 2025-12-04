#!/bin/bash

# Deploy to Staging Environment

set -e

echo "=========================================="
echo "Deploying to STAGING Environment"
echo "=========================================="
echo

INVENTORY="inventory/staging/hosts.ini"

# Check if inventory exists
if [ ! -f "$INVENTORY" ]; then
    echo "ERROR: Staging inventory not found!"
    echo "Please run: ./scripts/provision_staging.sh first"
    exit 1
fi

echo "Using inventory: $INVENTORY"
echo

# Run playbook
ansible-playbook -i "$INVENTORY" playbook.yml "$@"

echo
echo "=========================================="
echo "Staging Deployment Complete!"
echo "=========================================="
echo
echo "Test your staging application:"
echo "  curl http://\$(grep staging-host01 $INVENTORY | awk '{print \$2}' | cut -d= -f2):8081/health"
echo