#!/usr/bin/env bash
set -e

# Lab 14: Taint Without Toleration - Teardown Script
# Cleans up all lab resources AND removes the taint from the node

LAB_NAME="lab-14"

echo "=== Lab 14: Taint Without Toleration - Teardown ==="
echo ""

# Delete the namespace (which removes all resources in it)
echo "Deleting namespace '${LAB_NAME}'..."
kubectl delete namespace "${LAB_NAME}" --ignore-not-found

# IMPORTANT: Remove the taint from the node
# This is critical to not leave the cluster in a broken state
echo "Removing taint from node..."
NODE_NAME=$(kubectl get nodes -o jsonpath='{.items[0].metadata.name}')
kubectl taint nodes "${NODE_NAME}" dedicated=special:NoSchedule- 2>/dev/null || true

echo ""
echo "=== Lab 14 Cleaned Up ==="
echo ""
