#!/usr/bin/env bash
set -e

# Lab 03: ImagePullBackOff - Registry Authentication - Verification Script
# Checks if the deployment has at least one running pod
# Exit 0 = solved, Exit 1 = not solved

LAB_NAME="lab-03"
DEPLOYMENT_NAME="private-app"

echo "=== Lab 03: ImagePullBackOff - Registry Authentication - Verification ==="
echo ""

# Check if namespace exists
if ! kubectl get namespace "${LAB_NAME}" > /dev/null 2>&1; then
    echo "FAIL: Namespace '${LAB_NAME}' does not exist."
    echo "      Did you run setup.sh first?"
    exit 1
fi

# Check if deployment exists
if ! kubectl get deployment "${DEPLOYMENT_NAME}" -n "${LAB_NAME}" > /dev/null 2>&1; then
    echo "FAIL: Deployment '${DEPLOYMENT_NAME}' does not exist in namespace '${LAB_NAME}'."
    echo "      Did you run setup.sh first?"
    exit 1
fi

# Check if deployment has at least 1 ready replica
READY_REPLICAS=$(kubectl get deployment "${DEPLOYMENT_NAME}" -n "${LAB_NAME}" -o jsonpath='{.status.readyReplicas}' 2>/dev/null || echo "0")
READY_REPLICAS=${READY_REPLICAS:-0}

if [[ "${READY_REPLICAS}" -ge 1 ]]; then
    echo "SUCCESS: Deployment '${DEPLOYMENT_NAME}' has ${READY_REPLICAS} ready replica(s)."
    echo ""
    echo "Lab 03 PASSED!"
    echo ""
    exit 0
else
    echo "FAIL: Deployment '${DEPLOYMENT_NAME}' has no ready replicas."
    echo ""
    echo "Current state:"
    kubectl get deployment "${DEPLOYMENT_NAME}" -n "${LAB_NAME}"
    kubectl get pods -n "${LAB_NAME}"
    echo ""
    echo "Lab 03 NOT SOLVED"
    echo ""
    exit 1
fi
