#!/usr/bin/env bash
set -e

# Lab runner helper script for k8s-training
# Provides convenient commands for managing labs

# Get the directory where this script is located
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
LABS_DIR="${REPO_ROOT}/part2-labs"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

usage() {
    echo "Usage: $0 <command> [lab-number]"
    echo ""
    echo "Commands:"
    echo "  setup <NN>     Run setup.sh for lab NN (e.g., setup 00)"
    echo "  teardown <NN>  Run teardown.sh for lab NN"
    echo "  verify <NN>    Run verify.sh for lab NN"
    echo "  status         Show which labs exist and their directories"
    echo "  list           List all available labs"
    echo "  --help, -h     Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0 setup 00        # Set up lab 00 (sanity check)"
    echo "  $0 verify 01       # Verify lab 01 is solved"
    echo "  $0 teardown 00     # Clean up lab 00"
    echo "  $0 list            # Show all available labs"
    echo ""
}

# Find lab directory by number (pattern: NN-*)
find_lab_dir() {
    local lab_num="$1"
    local lab_dir

    # Find directories matching the pattern NN-* (excluding _template)
    lab_dir=$(find "${LABS_DIR}" -maxdepth 1 -type d -name "${lab_num}-*" | head -n 1)

    if [[ -z "${lab_dir}" ]]; then
        echo ""
        return 1
    fi

    echo "${lab_dir}"
}

# List all available labs
list_labs() {
    echo "=== Available Labs ==="
    echo ""

    local count=0
    for lab_dir in "${LABS_DIR}"/[0-9][0-9]-*/; do
        if [[ -d "${lab_dir}" ]]; then
            local lab_name=$(basename "${lab_dir}")
            local lab_num="${lab_name%%-*}"
            local lab_title="${lab_name#*-}"
            echo "  ${lab_num}  ${lab_title}"
            count=$((count + 1))
        fi
    done

    if [[ ${count} -eq 0 ]]; then
        echo "  No labs found."
        echo ""
        echo "Labs should be in: ${LABS_DIR}/<NN>-<name>/"
    fi

    echo ""
    echo "Total: ${count} lab(s)"
    echo ""
}

# Show status of labs
show_status() {
    echo "=== Lab Status ==="
    echo ""
    echo "Labs directory: ${LABS_DIR}"
    echo ""

    list_labs
}

# Run a script for a lab
run_lab_script() {
    local command="$1"
    local lab_num="$2"
    local script_name="${command}.sh"

    if [[ -z "${lab_num}" ]]; then
        echo -e "${RED}ERROR: Lab number required${NC}"
        echo ""
        usage
        exit 1
    fi

    # Find the lab directory
    local lab_dir
    lab_dir=$(find_lab_dir "${lab_num}")

    if [[ -z "${lab_dir}" ]]; then
        echo -e "${RED}ERROR: Lab '${lab_num}' not found${NC}"
        echo ""
        echo "Looking for: ${LABS_DIR}/${lab_num}-*/"
        echo ""
        echo "Available labs:"
        list_labs
        exit 1
    fi

    local script_path="${lab_dir}/${script_name}"

    if [[ ! -f "${script_path}" ]]; then
        echo -e "${RED}ERROR: Script not found: ${script_path}${NC}"
        exit 1
    fi

    if [[ ! -x "${script_path}" ]]; then
        echo -e "${YELLOW}WARNING: Script is not executable, running with bash${NC}"
        bash "${script_path}"
    else
        "${script_path}"
    fi
}

# Main command dispatcher
main() {
    local command="${1:-}"

    case "${command}" in
        setup|teardown|verify)
            run_lab_script "${command}" "${2:-}"
            ;;
        status)
            show_status
            ;;
        list)
            list_labs
            ;;
        --help|-h|help|"")
            usage
            ;;
        *)
            echo -e "${RED}ERROR: Unknown command '${command}'${NC}"
            echo ""
            usage
            exit 1
            ;;
    esac
}

main "$@"
