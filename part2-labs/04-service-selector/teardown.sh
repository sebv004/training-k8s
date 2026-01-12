#!/usr/bin/env bash
set -e

# Lab 04: Service Selector Mismatch - Teardown Script
# Cleans up all lab resources

LAB_NAME="lab-04"

echo "=== Lab 04: Service Selector Mismatch - Teardown ==="
echo ""

# Delete the namespace (which removes all resources in it)
echo "Deleting namespace '${LAB_NAME}'..."
kubectl delete namespace "${LAB_NAME}" --ignore-not-found

echo ""
echo "=== Lab 04 Cleaned Up ==="
echo ""
