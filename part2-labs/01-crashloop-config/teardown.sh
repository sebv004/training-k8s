#!/usr/bin/env bash
set -e

# Lab 01: CrashLoopBackOff - Configuration Error - Teardown Script
# Cleans up all lab resources

LAB_NAME="lab-01"

echo "=== Lab 01: CrashLoopBackOff - Configuration Error - Teardown ==="
echo ""

# Delete the namespace (which removes all resources in it)
echo "Deleting namespace '${LAB_NAME}'..."
kubectl delete namespace "${LAB_NAME}" --ignore-not-found

echo ""
echo "=== Lab 01 Cleaned Up ==="
echo ""
