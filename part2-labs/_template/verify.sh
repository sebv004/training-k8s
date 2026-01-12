#!/usr/bin/env bash
set -e

# Lab XX: [Title] - Verification Script
# Checks if the lab has been solved correctly
# Exit 0 = solved, Exit 1 = not solved

LAB_NAME="lab-xx"  # Update for each lab

echo "=== Lab XX: [Title] - Verification ==="
echo ""

# Check if namespace exists
if ! kubectl get namespace "${LAB_NAME}" > /dev/null 2>&1; then
    echo "FAIL: Namespace '${LAB_NAME}' does not exist."
    echo "      Did you run setup.sh first?"
    exit 1
fi

# TODO: Add lab-specific verification checks here
# Example checks:
# - Check if pods are running
# - Check if services are accessible
# - Check if deployments have desired replicas
# - Check if configmaps/secrets are correct

# Placeholder - replace with actual verification logic
echo "TODO: Implement verification for this lab"
exit 1
