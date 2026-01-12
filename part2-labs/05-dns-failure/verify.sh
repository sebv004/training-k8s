#!/usr/bin/env bash
set -e

# Lab 05: DNS Resolution Failure - Verification Script
# Checks if DNS resolution works from the pod
# Exit 0 = solved, Exit 1 = not solved

LAB_NAME="lab-05"

echo "=== Lab 05: DNS Resolution Failure - Verification ==="
echo ""

# Check if namespace exists
if ! kubectl get namespace "${LAB_NAME}" > /dev/null 2>&1; then
    echo "FAIL: Namespace '${LAB_NAME}' does not exist."
    echo "      Did you run setup.sh first?"
    exit 1
fi

# Get a running pod
POD_NAME=$(kubectl get pods -n "${LAB_NAME}" -l app=webapp -o jsonpath='{.items[0].metadata.name}' 2>/dev/null || echo "")

if [ -z "$POD_NAME" ]; then
    echo "FAIL: No webapp pods found."
    exit 1
fi

# Test DNS resolution
echo "Testing DNS resolution from pod ${POD_NAME}..."
echo ""

# Try to resolve kubernetes.default service
DNS_RESULT=$(kubectl exec -n "${LAB_NAME}" "${POD_NAME}" -- nslookup kubernetes.default 2>&1 || echo "FAILED")

if echo "$DNS_RESULT" | grep -q "FAILED\|timed out\|can't resolve\|SERVFAIL"; then
    echo "FAIL: DNS resolution is still not working."
    echo ""
    echo "nslookup output:"
    echo "$DNS_RESULT"
    echo ""
    echo "Check that the NetworkPolicy allows DNS egress traffic."
    exit 1
fi

echo "DNS resolution test:"
echo "$DNS_RESULT" | head -5
echo ""
echo "SUCCESS! DNS resolution is working."
echo "The NetworkPolicy now correctly allows DNS traffic."
echo ""
exit 0
