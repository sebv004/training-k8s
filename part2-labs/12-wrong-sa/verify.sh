#!/usr/bin/env bash
set -e

# Lab 12: Wrong ServiceAccount - Verification Script
# Checks if the pod is using the correct ServiceAccount and can list pods
# Exit 0 = solved, Exit 1 = not solved

LAB_NAME="lab-12"

echo "=== Lab 12: Wrong ServiceAccount - Verification ==="
echo ""

# Check if namespace exists
if ! kubectl get namespace "${LAB_NAME}" > /dev/null 2>&1; then
    echo "FAIL: Namespace '${LAB_NAME}' does not exist."
    echo "      Did you run setup.sh first?"
    exit 1
fi

# Get the pod name
POD_NAME=$(kubectl get pods -n "${LAB_NAME}" -l app=api-client -o jsonpath='{.items[0].metadata.name}' 2>/dev/null)

if [ -z "$POD_NAME" ]; then
    echo "FAIL: No api-client pod found."
    exit 1
fi

# Check which ServiceAccount the pod is using
echo "Checking which ServiceAccount the pod is using..."
CURRENT_SA=$(kubectl get pod -n "${LAB_NAME}" "${POD_NAME}" -o jsonpath='{.spec.serviceAccountName}')

if [ "$CURRENT_SA" != "api-sa" ]; then
    echo ""
    echo "FAIL: Pod is still using ServiceAccount '${CURRENT_SA}' instead of 'api-sa'."
    echo ""
    echo "The deployment needs to specify: serviceAccountName: api-sa"
    echo ""
    exit 1
fi

echo "Pod is using the correct ServiceAccount: api-sa"
echo ""

# Verify the pod can list pods by checking recent logs
echo "Checking pod logs for successful API calls..."
RECENT_LOGS=$(kubectl logs -n "${LAB_NAME}" "${POD_NAME}" --tail=20 2>/dev/null || echo "")

if echo "$RECENT_LOGS" | grep -q "NAME"; then
    echo ""
    echo "SUCCESS! The ServiceAccount assignment has been fixed."
    echo "The api-client pod is now using api-sa and can list pods."
    echo ""
    echo "Recent successful output from pod:"
    echo "$RECENT_LOGS" | tail -10
    echo ""
    exit 0
fi

# If still showing forbidden, fail
if echo "$RECENT_LOGS" | grep -q "forbidden"; then
    echo ""
    echo "FAIL: Pod logs still show 'forbidden' errors."
    echo "      The pod may need to be restarted to pick up the new ServiceAccount."
    echo ""
    echo "Try restarting the deployment:"
    echo "  kubectl rollout restart deployment/api-client -n ${LAB_NAME}"
    echo ""
    exit 1
fi

echo ""
echo "WARNING: Could not determine success from logs. Pod is using correct SA."
echo "Try restarting the deployment if the logs still show errors."
echo ""
exit 0
