#!/usr/bin/env bash
set -e

# Lab 19: kube-proxy Failure (Service Routing Broken) - Verification Script
# Checks if kube-proxy is running and services are reachable
# Exit 0 = solved, Exit 1 = not solved

LAB_NAME="lab-19"

echo "=== Lab 19: kube-proxy Failure (Service Routing Broken) - Verification ==="
echo ""

# Check if namespace exists
if ! kubectl get namespace "${LAB_NAME}" > /dev/null 2>&1; then
    echo "FAIL: Namespace '${LAB_NAME}' does not exist."
    echo "      Did you run setup.sh first?"
    exit 1
fi

# Check if kube-proxy pods are running
echo "Checking if kube-proxy is running..."
KUBE_PROXY_PODS=$(kubectl get pods -n kube-system -l k8s-app=kube-proxy --no-headers 2>/dev/null | grep -c "Running" 2>/dev/null || true)
KUBE_PROXY_PODS=${KUBE_PROXY_PODS:-0}

if [[ "${KUBE_PROXY_PODS}" -eq 0 ]]; then
    echo "FAIL: kube-proxy is not running."
    echo ""
    echo "Current kube-system DaemonSets:"
    kubectl get daemonsets -n kube-system
    echo ""
    echo "Lab 19 NOT SOLVED"
    echo ""
    exit 1
fi

echo "SUCCESS: kube-proxy is running (${KUBE_PROXY_PODS} pod(s))."

# Check if debug pod exists
if ! kubectl get pod debug-pod -n "${LAB_NAME}" > /dev/null 2>&1; then
    echo "FAIL: Debug pod not found in namespace '${LAB_NAME}'."
    echo "      Did you run setup.sh first?"
    exit 1
fi

# Get service ClusterIP
SERVICE_IP=$(kubectl get svc backend-svc -n "${LAB_NAME}" -o jsonpath='{.spec.clusterIP}' 2>/dev/null || echo "")

if [[ -z "${SERVICE_IP}" ]]; then
    echo "FAIL: Service 'backend-svc' not found in namespace '${LAB_NAME}'."
    exit 1
fi

echo "Service ClusterIP: ${SERVICE_IP}"

# Test service connectivity
echo "Testing service connectivity..."
if kubectl exec debug-pod -n "${LAB_NAME}" -- curl -s --connect-timeout 10 "http://${SERVICE_IP}" > /dev/null 2>&1; then
    echo "SUCCESS: Service is reachable via ClusterIP."
    echo ""
    echo "Service routing is working!"
    echo ""
    echo "Lab 19 PASSED!"
    echo ""
    exit 0
else
    echo "FAIL: Service is not reachable via ClusterIP."
    echo ""
    echo "kube-proxy is running but service connectivity failed."
    echo "This may take a few seconds after kube-proxy starts for iptables rules to be created."
    echo ""
    echo "Wait a moment and try again."
    echo ""
    echo "Lab 19 NOT SOLVED"
    echo ""
    exit 1
fi
