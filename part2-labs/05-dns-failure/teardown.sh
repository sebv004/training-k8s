#!/usr/bin/env bash
set -e

# Lab 05: DNS Resolution Failure - Teardown Script
# Cleans up all lab resources

LAB_NAME="lab-05"

echo "=== Lab 05: DNS Resolution Failure - Teardown ==="
echo ""

# Delete the namespace (which removes all resources in it)
echo "Deleting namespace '${LAB_NAME}'..."
kubectl delete namespace "${LAB_NAME}" --ignore-not-found

echo ""
echo "=== Lab 05 Cleaned Up ==="
echo ""
