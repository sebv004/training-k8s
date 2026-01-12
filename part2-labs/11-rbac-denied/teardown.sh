#!/usr/bin/env bash
set -e

# Lab 11: RBAC Permission Denied - Teardown Script

LAB_NAME="lab-11"

echo "=== Lab 11: RBAC Permission Denied - Teardown ==="
echo ""

echo "Deleting namespace '${LAB_NAME}'..."
kubectl delete namespace "${LAB_NAME}" --ignore-not-found

echo ""
echo "Lab 11 cleaned up."
echo ""
