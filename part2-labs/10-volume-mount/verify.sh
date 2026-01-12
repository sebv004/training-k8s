#!/usr/bin/env bash
set -e

# Lab 10: Volume Mount Failure - Wrong subPath - Verification Script
# Checks if pod is running and config file exists with content
# Exit 0 = solved, Exit 1 = not solved

LAB_NAME="lab-10"
DEPLOYMENT_NAME="app"

echo "=== Lab 10: Volume Mount Failure - Wrong subPath - Verification ==="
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
    exit 1
fi

# Check if deployment has at least 1 ready replica
READY_REPLICAS=$(kubectl get deployment "${DEPLOYMENT_NAME}" -n "${LAB_NAME}" -o jsonpath='{.status.readyReplicas}' 2>/dev/null || echo "0")
READY_REPLICAS=${READY_REPLICAS:-0}

if [[ "${READY_REPLICAS}" -lt 1 ]]; then
    echo "FAIL: Deployment '${DEPLOYMENT_NAME}' has no ready replicas."
    echo ""
    echo "Current state:"
    kubectl get deployment "${DEPLOYMENT_NAME}" -n "${LAB_NAME}"
    kubectl get pods -n "${LAB_NAME}"
    echo ""
    POD_NAME=$(kubectl get pods -n "${LAB_NAME}" -l app=myapp -o jsonpath='{.items[0].metadata.name}' 2>/dev/null || echo "")
    if [[ -n "$POD_NAME" ]]; then
        echo "Recent logs:"
        kubectl logs "${POD_NAME}" -n "${LAB_NAME}" --tail=10 2>/dev/null || true
    fi
    echo ""
    echo "Lab 10 NOT SOLVED"
    echo ""
    exit 1
fi

echo "Deployment has ${READY_REPLICAS} ready replica(s)."

# Get the pod name
POD_NAME=$(kubectl get pods -n "${LAB_NAME}" -l app=myapp -o jsonpath='{.items[0].metadata.name}')

# Verify config file exists and has content
echo "Checking config file in pod..."
CONFIG_CHECK=$(kubectl exec "${POD_NAME}" -n "${LAB_NAME}" -- cat /etc/app/config.yaml 2>/dev/null || echo "FILE_NOT_FOUND")

if [[ "${CONFIG_CHECK}" == "FILE_NOT_FOUND" ]]; then
    echo "FAIL: Config file /etc/app/config.yaml not found in pod."
    echo ""
    echo "Lab 10 NOT SOLVED"
    echo ""
    exit 1
fi

if [[ -z "${CONFIG_CHECK}" ]]; then
    echo "FAIL: Config file exists but is empty."
    echo ""
    echo "Lab 10 NOT SOLVED"
    echo ""
    exit 1
fi

echo "Config file exists and has content."
echo ""
echo "SUCCESS: App is running with correct config!"
echo ""
echo "Lab 10 PASSED!"
echo ""
exit 0
