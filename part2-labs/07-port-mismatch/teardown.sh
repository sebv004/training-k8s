#!/usr/bin/env bash
set -e

# Lab 07: Service Port Mismatch - Teardown Script
# Cleans up all lab resources

LAB_NAME="lab-07"

echo "=== Lab 07: Service Port Mismatch - Teardown ==="
echo ""

# Delete the namespace (which removes all resources in it)
echo "Deleting namespace '${LAB_NAME}'..."
kubectl delete namespace "${LAB_NAME}" --ignore-not-found

echo ""
echo "=== Lab 07 Cleaned Up ==="
echo ""
