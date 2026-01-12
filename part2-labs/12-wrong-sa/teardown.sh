#!/usr/bin/env bash
set -e

# Lab 12: Wrong ServiceAccount - Teardown Script

LAB_NAME="lab-12"

echo "=== Lab 12: Wrong ServiceAccount - Teardown ==="
echo ""

echo "Deleting namespace '${LAB_NAME}'..."
kubectl delete namespace "${LAB_NAME}" --ignore-not-found

echo ""
echo "Lab 12 cleaned up."
echo ""
