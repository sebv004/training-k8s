#!/usr/bin/env bash
set -e

# Lab 08: PVC Pending - No Matching PV - Teardown Script

LAB_NAME="lab-08"

echo "=== Lab 08: PVC Pending - No Matching PV - Teardown ==="
echo ""

# Delete the namespace (this will clean up all resources)
echo "Deleting namespace '${LAB_NAME}'..."
kubectl delete namespace "${LAB_NAME}" --ignore-not-found=true

# Clean up any PVs created for this lab
echo "Cleaning up any PVs created for lab-08..."
kubectl delete pv lab-08-pv --ignore-not-found=true 2>/dev/null || true

echo ""
echo "=== Lab 08 Teardown Complete ==="
echo ""
