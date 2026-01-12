#!/usr/bin/env bash
set -e

# Lab XX: [Title] - Teardown Script
# Cleans up all lab resources

LAB_NAME="lab-xx"  # Update for each lab

echo "=== Lab XX: [Title] - Teardown ==="
echo ""

# Delete the namespace (which removes all resources in it)
echo "Deleting namespace '${LAB_NAME}'..."
kubectl delete namespace "${LAB_NAME}" --ignore-not-found

echo ""
echo "=== Lab XX Cleaned Up ==="
echo ""
