#!/usr/bin/env bash
set -e

# Lab 13: Insufficient Resources - Teardown Script
# Cleans up all lab resources

LAB_NAME="lab-13"

echo "=== Lab 13: Insufficient Resources - Teardown ==="
echo ""

# Delete the namespace (which removes all resources in it)
echo "Deleting namespace '${LAB_NAME}'..."
kubectl delete namespace "${LAB_NAME}" --ignore-not-found

echo ""
echo "=== Lab 13 Cleaned Up ==="
echo ""
