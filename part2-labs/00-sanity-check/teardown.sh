#!/usr/bin/env bash
set -e

# Lab 00: Sanity Check - Teardown Script
# Cleans up all lab resources

LAB_NAME="lab-00"

echo "=== Lab 00: Sanity Check - Teardown ==="
echo ""

# Delete the namespace (which removes all resources in it)
echo "Deleting namespace '${LAB_NAME}'..."
kubectl delete namespace "${LAB_NAME}" --ignore-not-found

echo ""
echo "=== Lab 00 Cleaned Up ==="
echo ""
