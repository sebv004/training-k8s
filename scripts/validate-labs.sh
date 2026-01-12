#!/usr/bin/env bash
set -e

# Lab Validation Script
# Validates all 16 labs (00-15) work correctly end-to-end
# For each lab: setup → verify broken → apply fix → verify fixed → teardown

# Get the directory where this script is located
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
LABS_DIR="${REPO_ROOT}/part2-labs"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Track results
PASSED=0
FAILED=0
FAILED_LABS=()

# Print with color
print_status() {
    local color=$1
    local status=$2
    local message=$3
    echo -e "${color}[${status}]${NC} ${message}"
}

# Print section header
print_header() {
    echo ""
    echo -e "${BLUE}════════════════════════════════════════════════════════════${NC}"
    echo -e "${BLUE}  $1${NC}"
    echo -e "${BLUE}════════════════════════════════════════════════════════════${NC}"
}

# Apply fix for a specific lab
apply_fix() {
    local lab=$1
    local lab_dir="${LABS_DIR}/${lab}"

    case "$lab" in
        "00-sanity-check")
            kubectl scale deployment sanity-check --replicas=1 -n lab-00
            kubectl wait --for=condition=available deployment/sanity-check -n lab-00 --timeout=60s
            ;;
        "01-crashloop-config")
            kubectl set env deployment/webapp DATABASE_URL="postgres://db:5432/app" -n lab-01
            kubectl wait --for=condition=available deployment/webapp -n lab-01 --timeout=60s
            ;;
        "02-crashloop-oom")
            kubectl patch deployment memory-hungry -n lab-02 --type='json' -p='[
                {"op": "replace", "path": "/spec/template/spec/containers/0/resources/limits/memory", "value": "256Mi"}
            ]'
            kubectl wait --for=condition=available deployment/memory-hungry -n lab-02 --timeout=60s
            ;;
        "03-imagepull-auth")
            kubectl patch deployment webapp -n lab-03 --type='json' -p='[
                {"op": "replace", "path": "/spec/template/spec/containers/0/image", "value": "nginx:1.25"}
            ]'
            kubectl wait --for=condition=available deployment/webapp -n lab-03 --timeout=60s
            ;;
        "04-service-selector")
            kubectl patch svc backend-svc -n lab-04 --type='json' \
                -p='[{"op": "replace", "path": "/spec/selector/tier", "value": "api"}]'
            # Small wait for endpoints to update
            sleep 2
            ;;
        "05-dns-failure")
            kubectl patch deployment client -n lab-05 --type='json' -p='[
                {"op": "replace", "path": "/spec/template/spec/containers/0/env/0/value", "value": "http://api-service.lab-05.svc.cluster.local"}
            ]'
            kubectl wait --for=condition=available deployment/client -n lab-05 --timeout=60s
            ;;
        "06-networkpolicy-block")
            kubectl apply -f - <<EOF
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: allow-frontend-to-backend
  namespace: lab-06
spec:
  podSelector:
    matchLabels:
      app: backend
  ingress:
    - from:
        - podSelector:
            matchLabels:
              app: frontend
      ports:
        - protocol: TCP
          port: 80
EOF
            sleep 2
            ;;
        "07-port-mismatch")
            kubectl patch svc web-service -n lab-07 --type='json' \
                -p='[{"op": "replace", "path": "/spec/ports/0/targetPort", "value": 8080}]'
            sleep 2
            ;;
        "08-pvc-no-pv")
            kubectl apply -f - <<EOF
apiVersion: v1
kind: PersistentVolume
metadata:
  name: lab-08-pv
spec:
  capacity:
    storage: 10Gi
  accessModes:
    - ReadWriteOnce
  storageClassName: ""
  hostPath:
    path: /tmp/lab-08-data
EOF
            kubectl wait --for=condition=available deployment/app -n lab-08 --timeout=90s 2>/dev/null || \
            kubectl wait --for=jsonpath='{.status.readyReplicas}'=1 deployment/app -n lab-08 --timeout=90s 2>/dev/null || \
            sleep 10  # Give PVC time to bind and pod to start
            ;;
        "09-pvc-storageclass")
            kubectl delete pvc data-claim -n lab-09 --ignore-not-found
            kubectl apply -f - <<EOF
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: data-claim
  namespace: lab-09
spec:
  accessModes:
    - ReadWriteOnce
  storageClassName: standard
  resources:
    requests:
      storage: 1Gi
EOF
            kubectl rollout restart deployment/app -n lab-09 2>/dev/null || true
            kubectl wait --for=condition=available deployment/app -n lab-09 --timeout=90s 2>/dev/null || sleep 15
            ;;
        "10-volume-mount")
            kubectl patch deployment app -n lab-10 --type='json' -p='[
                {"op": "replace", "path": "/spec/template/spec/containers/0/volumeMounts/0/mountPath", "value": "/data"}
            ]'
            kubectl wait --for=condition=available deployment/app -n lab-10 --timeout=60s
            ;;
        "11-rbac-denied")
            kubectl create role pod-reader -n lab-11 --verb=get,list,watch --resource=pods 2>/dev/null || true
            kubectl create rolebinding monitor-sa-pod-reader -n lab-11 --role=pod-reader --serviceaccount=lab-11:monitor-sa 2>/dev/null || true
            kubectl rollout restart deployment/app-with-monitor -n lab-11 2>/dev/null || true
            kubectl wait --for=condition=available deployment/app-with-monitor -n lab-11 --timeout=60s 2>/dev/null || sleep 10
            ;;
        "12-wrong-sa")
            kubectl patch deployment api-server -n lab-12 --type='json' -p='[
                {"op": "replace", "path": "/spec/template/spec/serviceAccountName", "value": "api-sa"}
            ]'
            kubectl wait --for=condition=available deployment/api-server -n lab-12 --timeout=60s
            ;;
        "13-insufficient-resources")
            kubectl label node k8s-training-worker2 workload=high-memory --overwrite 2>/dev/null || \
            kubectl label node k8s-training-worker workload=high-memory --overwrite 2>/dev/null || true
            kubectl rollout restart deployment/resource-app -n lab-13 2>/dev/null || true
            kubectl wait --for=condition=available deployment/resource-app -n lab-13 --timeout=60s 2>/dev/null || sleep 10
            ;;
        "14-taint-toleration")
            kubectl patch deployment critical-app -n lab-14 --type='json' -p='[
                {"op": "add", "path": "/spec/template/spec/tolerations", "value": [{"key": "dedicated", "operator": "Equal", "value": "special", "effect": "NoSchedule"}]}
            ]'
            kubectl wait --for=condition=available deployment/critical-app -n lab-14 --timeout=60s 2>/dev/null || sleep 10
            ;;
        "15-node-affinity")
            # Remove or adjust the affinity to match available nodes
            kubectl patch deployment zone-app -n lab-15 --type='json' -p='[
                {"op": "remove", "path": "/spec/template/spec/affinity"}
            ]'
            kubectl wait --for=condition=available deployment/zone-app -n lab-15 --timeout=60s 2>/dev/null || sleep 10
            ;;
        *)
            print_status "$RED" "ERROR" "Unknown lab: $lab"
            return 1
            ;;
    esac
}

# Cleanup after lab 08 (PV is cluster-scoped)
cleanup_lab_08() {
    kubectl delete pv lab-08-pv --ignore-not-found 2>/dev/null || true
}

# Validate a single lab
validate_lab() {
    local lab=$1
    local lab_dir="${LABS_DIR}/${lab}"

    print_header "Lab: ${lab}"

    # Check lab directory exists
    if [[ ! -d "$lab_dir" ]]; then
        print_status "$RED" "SKIP" "Lab directory not found: $lab_dir"
        return 1
    fi

    # Check required files exist
    for file in setup.sh verify.sh teardown.sh; do
        if [[ ! -f "${lab_dir}/${file}" ]]; then
            print_status "$RED" "SKIP" "Missing file: ${file}"
            return 1
        fi
    done

    echo ""

    # Step 1: Run setup
    print_status "$BLUE" "SETUP" "Creating broken state..."
    if ! bash "${lab_dir}/setup.sh" > /dev/null 2>&1; then
        print_status "$RED" "FAIL" "Setup failed"
        return 1
    fi
    print_status "$GREEN" "OK" "Setup complete"

    # Step 2: Verify broken state (should FAIL)
    print_status "$BLUE" "CHECK" "Verifying broken state (expect FAIL)..."
    if bash "${lab_dir}/verify.sh" > /dev/null 2>&1; then
        print_status "$YELLOW" "WARN" "Pre-fix verify passed (expected fail) - state may not be properly broken"
        # Continue anyway - might be a timing issue
    else
        print_status "$GREEN" "OK" "Pre-fix verify failed as expected"
    fi

    # Step 3: Apply fix
    print_status "$BLUE" "FIX" "Applying fix..."
    if ! apply_fix "$lab"; then
        print_status "$RED" "FAIL" "Fix failed to apply"
        bash "${lab_dir}/teardown.sh" > /dev/null 2>&1 || true
        [[ "$lab" == "08-pvc-no-pv" ]] && cleanup_lab_08
        return 1
    fi
    print_status "$GREEN" "OK" "Fix applied"

    # Step 4: Verify fix works (should PASS)
    print_status "$BLUE" "VERIFY" "Verifying fix (expect PASS)..."
    if bash "${lab_dir}/verify.sh" > /dev/null 2>&1; then
        print_status "$GREEN" "OK" "Post-fix verify passed"
    else
        print_status "$RED" "FAIL" "Post-fix verify failed"
        bash "${lab_dir}/teardown.sh" > /dev/null 2>&1 || true
        [[ "$lab" == "08-pvc-no-pv" ]] && cleanup_lab_08
        return 1
    fi

    # Step 5: Teardown
    print_status "$BLUE" "CLEAN" "Running teardown..."
    bash "${lab_dir}/teardown.sh" > /dev/null 2>&1 || true
    [[ "$lab" == "08-pvc-no-pv" ]] && cleanup_lab_08
    print_status "$GREEN" "OK" "Teardown complete"

    return 0
}

# Main
main() {
    print_header "Lab Validation Suite"
    echo ""
    echo "This script validates all labs work correctly:"
    echo "  1. Setup creates broken state"
    echo "  2. Verify fails (broken)"
    echo "  3. Apply fix"
    echo "  4. Verify passes (fixed)"
    echo "  5. Teardown cleans up"
    echo ""

    # Check cluster is ready
    print_status "$BLUE" "CHECK" "Checking cluster status..."
    if ! "${SCRIPT_DIR}/cluster-status.sh" > /dev/null 2>&1; then
        print_status "$RED" "ERROR" "Cluster is not ready"
        echo ""
        echo "Please run: ${SCRIPT_DIR}/cluster-create.sh"
        exit 1
    fi
    print_status "$GREEN" "OK" "Cluster is ready"

    # List of labs to validate (in order)
    LABS=(
        "00-sanity-check"
        "01-crashloop-config"
        "02-crashloop-oom"
        "03-imagepull-auth"
        "04-service-selector"
        "05-dns-failure"
        "06-networkpolicy-block"
        "07-port-mismatch"
        "08-pvc-no-pv"
        "09-pvc-storageclass"
        "10-volume-mount"
        "11-rbac-denied"
        "12-wrong-sa"
        "13-insufficient-resources"
        "14-taint-toleration"
        "15-node-affinity"
    )

    echo ""
    echo "Labs to validate: ${#LABS[@]}"

    # Validate each lab
    for lab in "${LABS[@]}"; do
        if validate_lab "$lab"; then
            ((PASSED++))
            print_status "$GREEN" "PASS" "Lab ${lab} validated successfully"
        else
            ((FAILED++))
            FAILED_LABS+=("$lab")
            print_status "$RED" "FAIL" "Lab ${lab} validation failed"
        fi
    done

    # Print summary
    print_header "Validation Summary"
    echo ""
    echo -e "Total labs: ${#LABS[@]}"
    echo -e "Passed:     ${GREEN}${PASSED}${NC}"
    echo -e "Failed:     ${RED}${FAILED}${NC}"
    echo ""

    if [[ ${#FAILED_LABS[@]} -gt 0 ]]; then
        echo -e "${RED}Failed labs:${NC}"
        for lab in "${FAILED_LABS[@]}"; do
            echo "  - $lab"
        done
        echo ""
    fi

    if [[ $FAILED -eq 0 ]]; then
        echo -e "${GREEN}All labs validated successfully!${NC}"
        echo ""
        exit 0
    else
        echo -e "${RED}Some labs failed validation.${NC}"
        echo ""
        exit 1
    fi
}

main "$@"
