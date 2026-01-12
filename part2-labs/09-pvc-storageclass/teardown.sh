#!/usr/bin/env bash
set -e

# Lab 09: PVC Pending - Wrong StorageClass - Teardown Script

LAB_NAME="lab-09"

echo "=== Lab 09: PVC Pending - Wrong StorageClass - Teardown ==="
echo ""

# Delete the namespace (this will clean up all resources)
echo "Deleting namespace '${LAB_NAME}'..."
kubectl delete namespace "${LAB_NAME}" --ignore-not-found=true

echo ""
echo "=== Lab 09 Teardown Complete ==="
echo ""
