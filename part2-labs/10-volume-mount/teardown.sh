#!/usr/bin/env bash
set -e

# Lab 10: Volume Mount Failure - Wrong subPath - Teardown Script

LAB_NAME="lab-10"

echo "=== Lab 10: Volume Mount Failure - Wrong subPath - Teardown ==="
echo ""

# Delete the namespace (this will clean up all resources)
echo "Deleting namespace '${LAB_NAME}'..."
kubectl delete namespace "${LAB_NAME}" --ignore-not-found=true

echo ""
echo "=== Lab 10 Teardown Complete ==="
echo ""
