#!/usr/bin/env bash
set -e

# Lab 06: NetworkPolicy Block - Verification Script
# Checks if frontend can reach backend
# Exit 0 = solved, Exit 1 = not solved

LAB_NAME="lab-06"

echo "=== Lab 06: NetworkPolicy Block - Verification ==="
echo ""

# Check if namespace exists
if ! kubectl get namespace "${LAB_NAME}" > /dev/null 2>&1; then
    echo "FAIL: Namespace '${LAB_NAME}' does not exist."
    echo "      Did you run setup.sh first?"
    exit 1
fi

# Get frontend pod name
FRONTEND_POD=$(kubectl get pods -n "${LAB_NAME}" -l app=frontend -o jsonpath='{.items[0].metadata.name}' 2>/dev/null || echo "")

if [ -z "$FRONTEND_POD" ]; then
    echo "FAIL: No frontend pods found."
    exit 1
fi

# Test connectivity from frontend to backend
echo "Testing connectivity from frontend to backend-svc..."
echo ""

RESPONSE=$(kubectl exec -n "${LAB_NAME}" "${FRONTEND_POD}" -- wget -q -O - --timeout=5 http://backend-svc 2>&1 || echo "CONNECTION_FAILED")

if echo "$RESPONSE" | grep -q "CONNECTION_FAILED\|timed out\|Connection refused"; then
    echo "FAIL: Frontend still cannot reach backend."
    echo ""
    echo "Connection test output:"
    echo "$RESPONSE"
    echo ""
    echo "Check the NetworkPolicy ingress rules."
    exit 1
fi

echo "Connection successful! Response from backend:"
echo "$RESPONSE" | head -5
echo ""
echo "SUCCESS! Frontend can now connect to backend."
echo "The NetworkPolicy has been fixed to allow frontend traffic."
echo ""
exit 0
