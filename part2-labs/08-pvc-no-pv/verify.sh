#!/usr/bin/env bash
set -e

# Lab 08: PVC Pending - No Matching PV - Verification Script
# Checks if PVC is Bound and deployment has running pods
# Exit 0 = solved, Exit 1 = not solved

LAB_NAME="lab-08"
PVC_NAME="data-claim"
DEPLOYMENT_NAME="app"

echo "=== Lab 08: PVC Pending - No Matching PV - Verification ==="
echo ""

# Check if namespace exists
if ! kubectl get namespace "${LAB_NAME}" > /dev/null 2>&1; then
    echo "FAIL: Namespace '${LAB_NAME}' does not exist."
    echo "      Did you run setup.sh first?"
    exit 1
fi

# Check if PVC exists
if ! kubectl get pvc "${PVC_NAME}" -n "${LAB_NAME}" > /dev/null 2>&1; then
    echo "FAIL: PVC '${PVC_NAME}' does not exist in namespace '${LAB_NAME}'."
    exit 1
fi

# Check PVC status
PVC_STATUS=$(kubectl get pvc "${PVC_NAME}" -n "${LAB_NAME}" -o jsonpath='{.status.phase}' 2>/dev/null || echo "Unknown")

if [[ "${PVC_STATUS}" != "Bound" ]]; then
    echo "FAIL: PVC '${PVC_NAME}' is not Bound (current status: ${PVC_STATUS})."
    echo ""
    echo "Current state:"
    kubectl get pvc -n "${LAB_NAME}"
    echo ""
    echo "Lab 08 NOT SOLVED"
    echo ""
    exit 1
fi

echo "PVC '${PVC_NAME}' is Bound."

# Check if deployment has at least 1 ready replica
READY_REPLICAS=$(kubectl get deployment "${DEPLOYMENT_NAME}" -n "${LAB_NAME}" -o jsonpath='{.status.readyReplicas}' 2>/dev/null || echo "0")
READY_REPLICAS=${READY_REPLICAS:-0}

if [[ "${READY_REPLICAS}" -ge 1 ]]; then
    echo "Deployment '${DEPLOYMENT_NAME}' has ${READY_REPLICAS} ready replica(s)."
    echo ""
    echo "SUCCESS: PVC is Bound and pods are running!"
    echo ""
    echo "Lab 08 PASSED!"
    echo ""
    exit 0
else
    echo "FAIL: Deployment '${DEPLOYMENT_NAME}' has no ready replicas."
    echo ""
    echo "Current state:"
    kubectl get deployment "${DEPLOYMENT_NAME}" -n "${LAB_NAME}"
    kubectl get pods -n "${LAB_NAME}"
    echo ""
    echo "Lab 08 NOT SOLVED"
    echo ""
    exit 1
fi
