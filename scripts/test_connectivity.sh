#!/bin/bash

# Test Ansible connectivity and basic commands

set -e

INVENTORY="inventory/hosts.ini"

echo "=========================================="
echo "Ansible Connectivity Tests"
echo "=========================================="
echo

# Check if inventory exists
if [ ! -f "$INVENTORY" ]; then
    echo "ERROR: Inventory file not found: $INVENTORY"
    echo "First start : ./scripts/provision_yc.sh"
    exit 1
fi

echo "Using inventory: $INVENTORY"
echo

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Test:1 Ping all hosts"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
ansible -i "$INVENTORY" all -m ping
echo

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Test 2: Gathering OS distribution info"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
ansible -i "$INVENTORY" all -m setup -a "filter=ansible_distribution*"
echo

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "Test 3: Uptime on all hosts"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
ansible -i "$INVENTORY" all -m command -a "uptime"
echo

echo "=========================================="
echo "All tests completed successfully!"
echo "=========================================="
echo
echo "Ansible ready. Now can be started:"
echo "  ansible-playbook -i $INVENTORY playbook.yml"
echo