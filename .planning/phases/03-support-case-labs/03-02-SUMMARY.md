# Phase 3 Plan 2: Networking Troubleshooting Labs Summary

**4 networking labs covering Service endpoints, DNS, NetworkPolicy ingress/egress, and port configuration debugging**

## Performance

- **Duration:** 5 min
- **Started:** 2026-01-12T12:51:55Z
- **Completed:** 2026-01-12T12:57:06Z
- **Tasks:** 4
- **Files modified:** 29

## Accomplishments

Created 4 networking troubleshooting labs covering Service and NetworkPolicy debugging scenarios.

### Labs Created

| Lab | Title | Failure Mode | Key Learning |
|-----|-------|--------------|--------------|
| 04-service-selector | Service Selector Mismatch | No endpoints (selector doesn't match labels) | `kubectl get endpoints` as first diagnostic |
| 05-dns-failure | DNS Resolution Failure | NetworkPolicy blocks DNS egress | DNS debugging with nslookup, allowing port 53 |
| 06-networkpolicy-block | NetworkPolicy Ingress Block | Ingress selector mismatch | NetworkPolicy ingress rules analysis |
| 07-port-mismatch | Service Port Mismatch | targetPort != containerPort | Endpoints existing != working service |

### Files Per Lab

Each lab contains:
- `README.md` - Support ticket format with hints
- `setup.sh` - Creates namespace and broken state
- `teardown.sh` - Cleans up namespace
- `verify.sh` - Tests if fix was applied correctly
- `SOLUTION.md` - Diagnosis steps, root cause, fix commands
- `manifests/` - YAML files for deployments, services, networkpolicies

## Key Configurations

**Lab 04 (Service Selector):**
- Deployment labels: `app: backend, tier: api`
- Service selector: `app: backend, tier: web` (tier mismatch)

**Lab 05 (DNS Failure):**
- NetworkPolicy: `policyTypes: [Egress]` with `egress: []`
- Blocks all egress including DNS to kube-system

**Lab 06 (NetworkPolicy Block):**
- Backend NetworkPolicy allows from: `app: api`
- Frontend pods have: `app: frontend` (blocked)

**Lab 07 (Port Mismatch):**
- Container: `containerPort: 80`
- Service: `targetPort: 8080` (mismatch)

## Verification Results

- All 4 lab directories created under `part2-labs/`
- Each lab has complete file set (7 files including manifests)
- `./scripts/lab.sh list` shows labs 04-07
- Scripts are executable
- Manifests have correct broken configurations

## Deviations from Plan

None - plan executed exactly as written.

## Teaching Progression

1. **Lab 04** introduces endpoint debugging - the foundation of Service troubleshooting
2. **Lab 05** teaches DNS debugging and NetworkPolicy egress rules
3. **Lab 06** covers NetworkPolicy ingress rules and label matching
4. **Lab 07** demonstrates that endpoints existing doesn't guarantee connectivity

This creates a natural progression from simpler (selector mismatch) to more subtle (port mismatch with valid endpoints) networking issues.

## Issues Encountered

None

## Next Phase Readiness

Ready for 03-03-PLAN.md (Storage scenarios)

---
*Phase: 03-support-case-labs*
*Completed: 2026-01-12*
