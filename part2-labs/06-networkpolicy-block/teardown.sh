#!/usr/bin/env bash
set -e

# Lab 06: NetworkPolicy Block - Teardown Script
# Cleans up all lab resources

LAB_NAME="lab-06"

echo "=== Lab 06: NetworkPolicy Block - Teardown ==="
echo ""

# Delete the namespace (which removes all resources in it)
echo "Deleting namespace '${LAB_NAME}'..."
kubectl delete namespace "${LAB_NAME}" --ignore-not-found

echo ""
echo "=== Lab 06 Cleaned Up ==="
echo ""
