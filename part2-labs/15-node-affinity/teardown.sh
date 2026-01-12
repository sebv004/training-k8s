#!/usr/bin/env bash
set -e

# Lab 15: Node Affinity Mismatch - Teardown Script
# Cleans up all lab resources and removes any labels added during the lab

LAB_NAME="lab-15"

echo "=== Lab 15: Node Affinity Mismatch - Teardown ==="
echo ""

# Delete the namespace (which removes all resources in it)
echo "Deleting namespace '${LAB_NAME}'..."
kubectl delete namespace "${LAB_NAME}" --ignore-not-found

# Remove the gpu label if it was added during the lab
echo "Removing gpu label from nodes (if present)..."
NODE_NAME=$(kubectl get nodes -o jsonpath='{.items[0].metadata.name}')
kubectl label nodes "${NODE_NAME}" gpu- 2>/dev/null || true

echo ""
echo "=== Lab 15 Cleaned Up ==="
echo ""
