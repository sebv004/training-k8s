#!/usr/bin/env bash
set -e

# Lab 03: ImagePullBackOff - Registry Authentication - Teardown Script
# Cleans up all lab resources

LAB_NAME="lab-03"

echo "=== Lab 03: ImagePullBackOff - Registry Authentication - Teardown ==="
echo ""

# Delete the namespace (which removes all resources in it)
echo "Deleting namespace '${LAB_NAME}'..."
kubectl delete namespace "${LAB_NAME}" --ignore-not-found

echo ""
echo "=== Lab 03 Cleaned Up ==="
echo ""
