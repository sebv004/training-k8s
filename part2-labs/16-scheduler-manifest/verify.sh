#!/usr/bin/env bash
set -e

# Lab 16: Scheduler Static Pod Manifest Error - Verification Script
# Checks if the scheduler is running and the test deployment has events
# Exit 0 = solved, Exit 1 = not solved

LAB_NAME="lab-16"
DEPLOYMENT_NAME="test-app"

echo "=== Lab 16: Scheduler Static Pod Manifest Error - Verification ==="
echo ""

# Check if namespace exists
if ! kubectl get namespace "${LAB_NAME}" > /dev/null 2>&1; then
    echo "FAIL: Namespace '${LAB_NAME}' does not exist."
    echo "      Did you run setup.sh first?"
    exit 1
fi

# Check if scheduler is running
echo "Checking if kube-scheduler is running..."
SCHEDULER_STATUS=$(kubectl get pods -n kube-system -l component=kube-scheduler -o jsonpath='{.items[0].status.phase}' 2>/dev/null || echo "NotFound")

if [[ "${SCHEDULER_STATUS}" != "Running" ]]; then
    echo "FAIL: kube-scheduler is not running (status: ${SCHEDULER_STATUS})"
    echo ""
    echo "Current kube-system pods with scheduler:"
    kubectl get pods -n kube-system | grep -i scheduler || echo "  (no scheduler pods found)"
    echo ""
    echo "Lab 16 NOT SOLVED"
    echo ""
    exit 1
fi

echo "SUCCESS: kube-scheduler is running."

# Check if deployment exists
if ! kubectl get deployment "${DEPLOYMENT_NAME}" -n "${LAB_NAME}" > /dev/null 2>&1; then
    echo "FAIL: Deployment '${DEPLOYMENT_NAME}' does not exist in namespace '${LAB_NAME}'."
    echo "      Did you run setup.sh first?"
    exit 1
fi

# Check if deployment has at least 1 ready replica (meaning pod was scheduled)
READY_REPLICAS=$(kubectl get deployment "${DEPLOYMENT_NAME}" -n "${LAB_NAME}" -o jsonpath='{.status.readyReplicas}' 2>/dev/null || echo "0")
READY_REPLICAS=${READY_REPLICAS:-0}

if [[ "${READY_REPLICAS}" -ge 1 ]]; then
    echo "SUCCESS: Deployment '${DEPLOYMENT_NAME}' has ${READY_REPLICAS} ready replica(s)."
    echo ""
    echo "The scheduler is working and pods are being scheduled!"
    echo ""
    echo "Lab 16 PASSED!"
    echo ""
    exit 0
else
    # Check if there are scheduling events on the pod
    POD_NAME=$(kubectl get pods -n "${LAB_NAME}" -l app=test-app -o jsonpath='{.items[0].metadata.name}' 2>/dev/null || echo "")
    if [[ -n "${POD_NAME}" ]]; then
        SCHEDULED_EVENT=$(kubectl get events -n "${LAB_NAME}" --field-selector "involvedObject.name=${POD_NAME},reason=Scheduled" -o jsonpath='{.items[0].reason}' 2>/dev/null || echo "")
        if [[ "${SCHEDULED_EVENT}" == "Scheduled" ]]; then
            echo "Pod has been scheduled but not yet ready. Waiting..."
            sleep 5
            READY_REPLICAS=$(kubectl get deployment "${DEPLOYMENT_NAME}" -n "${LAB_NAME}" -o jsonpath='{.status.readyReplicas}' 2>/dev/null || echo "0")
            READY_REPLICAS=${READY_REPLICAS:-0}
            if [[ "${READY_REPLICAS}" -ge 1 ]]; then
                echo "SUCCESS: Deployment '${DEPLOYMENT_NAME}' has ${READY_REPLICAS} ready replica(s)."
                echo ""
                echo "Lab 16 PASSED!"
                echo ""
                exit 0
            fi
        fi
    fi

    echo "FAIL: Deployment '${DEPLOYMENT_NAME}' has no ready replicas."
    echo ""
    echo "Current state:"
    kubectl get deployment "${DEPLOYMENT_NAME}" -n "${LAB_NAME}"
    kubectl get pods -n "${LAB_NAME}"
    echo ""
    echo "Pod events:"
    kubectl describe pod -l app=test-app -n "${LAB_NAME}" 2>/dev/null | grep -A 10 "Events:" || echo "  (no events found)"
    echo ""
    echo "Lab 16 NOT SOLVED"
    echo ""
    exit 1
fi
