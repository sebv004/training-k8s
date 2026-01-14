#!/usr/bin/env bash
set -e

# Lab 04: Service Selector Mismatch - Verification Script
# Checks if the Service now has endpoints
# Exit 0 = solved, Exit 1 = not solved

LAB_NAME="lab-04"

echo "=== Lab 04: Service Selector Mismatch - Verification ==="
echo ""

# Check if namespace exists
if ! kubectl get namespace "${LAB_NAME}" > /dev/null 2>&1; then
    echo "FAIL: Namespace '${LAB_NAME}' does not exist."
    echo "      Did you run setup.sh first?"
    exit 1
fi

# Check if the service has endpoints
echo "Checking if backend-svc has endpoints..."
ENDPOINTS=$(kubectl get endpoints backend-svc -n "${LAB_NAME}" -o jsonpath='{.subsets[*].addresses[*].ip}' 2>/dev/null || echo "")

if [ -z "$ENDPOINTS" ]; then
    echo ""
    echo "FAIL: Service 'backend-svc' has no endpoints."
    echo "      The selector still doesn't match the pod labels."
    echo ""
    echo "Current state:"
    echo "  Service selector:"
    kubectl get svc backend-svc -n "${LAB_NAME}" -o jsonpath='    {.spec.selector}' 2>/dev/null || true
    echo ""
    echo "  Pod labels:"
    kubectl get pods -n "${LAB_NAME}" -l app=backend -o jsonpath='    {.items[0].metadata.labels}' 2>/dev/null || true
    echo ""
    exit 1
fi

# Verify we can actually reach the service
echo "Endpoints found: ${ENDPOINTS}"
echo ""
echo "Testing connectivity to service..."
RESPONSE=$(kubectl run curl-test -n "${LAB_NAME}" --rm -i --restart=Never --image=curlimages/curl:latest -- -s -o /dev/null -w "%{http_code}" --connect-timeout 5 http://backend-svc 2>&1 | grep -oE '^[0-9]+' | head -1 || echo "")

if [ "$RESPONSE" != "200" ]; then
    echo ""
    echo "FAIL: Service has endpoints but connection failed (HTTP: ${RESPONSE:-timeout})."
    exit 1
fi

echo ""
echo "SUCCESS! The service selector has been fixed."
echo "Endpoints are now correctly pointing to the backend pods."
echo ""
exit 0
