#!/usr/bin/env bash
set -e

# Lab 07: Service Port Mismatch - Verification Script
# Checks if the service is accessible
# Exit 0 = solved, Exit 1 = not solved

LAB_NAME="lab-07"

echo "=== Lab 07: Service Port Mismatch - Verification ==="
echo ""

# Check if namespace exists
if ! kubectl get namespace "${LAB_NAME}" > /dev/null 2>&1; then
    echo "FAIL: Namespace '${LAB_NAME}' does not exist."
    echo "      Did you run setup.sh first?"
    exit 1
fi

# Get a running pod to test from
POD_NAME=$(kubectl get pods -n "${LAB_NAME}" -l app=web -o jsonpath='{.items[0].metadata.name}' 2>/dev/null || echo "")

if [ -z "$POD_NAME" ]; then
    echo "FAIL: No web pods found."
    exit 1
fi

# Test connectivity to the service
echo "Testing connectivity to web-svc..."
echo ""

RESPONSE=$(kubectl exec -n "${LAB_NAME}" "${POD_NAME}" -- wget -q -O - --timeout=5 http://web-svc 2>&1 || echo "CONNECTION_FAILED")

if echo "$RESPONSE" | grep -q "CONNECTION_FAILED\|Connection refused\|timed out"; then
    echo "FAIL: Service is still not accessible."
    echo ""
    echo "Connection test result:"
    echo "$RESPONSE"
    echo ""
    echo "Current service configuration:"
    kubectl get svc web-svc -n "${LAB_NAME}" -o jsonpath='  Port: {.spec.ports[0].port}, TargetPort: {.spec.ports[0].targetPort}'
    echo ""
    echo ""
    echo "Container port:"
    kubectl get pods -n "${LAB_NAME}" -l app=web -o jsonpath='  containerPort: {.items[0].spec.containers[0].ports[0].containerPort}'
    echo ""
    echo ""
    exit 1
fi

echo "Connection successful! Response:"
echo "$RESPONSE" | head -5
echo ""
echo "SUCCESS! The service port configuration has been fixed."
echo "Service targetPort now matches the container port."
echo ""
exit 0
