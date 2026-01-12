#!/usr/bin/env bash
set -e

# Lab 02: CrashLoopBackOff - OOMKilled - Teardown Script
# Cleans up all lab resources

LAB_NAME="lab-02"

echo "=== Lab 02: CrashLoopBackOff - OOMKilled - Teardown ==="
echo ""

# Delete the namespace (which removes all resources in it)
echo "Deleting namespace '${LAB_NAME}'..."
kubectl delete namespace "${LAB_NAME}" --ignore-not-found

echo ""
echo "=== Lab 02 Cleaned Up ==="
echo ""
