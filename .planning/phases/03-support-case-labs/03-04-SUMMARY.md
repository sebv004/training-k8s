# Phase 3 Plan 4: RBAC Troubleshooting Labs Summary

**2 RBAC troubleshooting labs covering permission denied and wrong ServiceAccount scenarios with kubectl auth can-i debugging patterns**

## Performance

- **Duration:** 2 min
- **Started:** 2026-01-12T13:58:41Z
- **Completed:** 2026-01-12T14:01:05Z
- **Tasks:** 2
- **Files modified:** 14

## Accomplishments
- Lab 11: ServiceAccount permission denied - teaches Role/RoleBinding creation
- Lab 12: Wrong ServiceAccount assignment - teaches SA inspection and debugging
- Both labs use realistic support ticket format with kubectl auth can-i patterns

## Files Created/Modified
- `part2-labs/11-rbac-denied/README.md` - Support ticket for permission denied scenario
- `part2-labs/11-rbac-denied/setup.sh` - Creates SA without permissions
- `part2-labs/11-rbac-denied/teardown.sh` - Cleanup script
- `part2-labs/11-rbac-denied/verify.sh` - Checks kubectl auth can-i and pod logs
- `part2-labs/11-rbac-denied/SOLUTION.md` - Role/RoleBinding creation solution
- `part2-labs/11-rbac-denied/manifests/serviceaccount.yaml` - SA without Role/RoleBinding
- `part2-labs/11-rbac-denied/manifests/deployment.yaml` - Pod using kubectl to list pods
- `part2-labs/12-wrong-sa/README.md` - Support ticket for wrong SA scenario
- `part2-labs/12-wrong-sa/setup.sh` - Creates correct RBAC but pod uses default SA
- `part2-labs/12-wrong-sa/teardown.sh` - Cleanup script
- `part2-labs/12-wrong-sa/verify.sh` - Checks pod SA assignment
- `part2-labs/12-wrong-sa/SOLUTION.md` - serviceAccountName fix solution
- `part2-labs/12-wrong-sa/manifests/serviceaccount.yaml` - api-sa ServiceAccount
- `part2-labs/12-wrong-sa/manifests/role.yaml` - Role with pod list permissions
- `part2-labs/12-wrong-sa/manifests/rolebinding.yaml` - Binds role to api-sa
- `part2-labs/12-wrong-sa/manifests/deployment.yaml` - Missing serviceAccountName (bug)

## Decisions Made
None - followed plan as specified

## Deviations from Plan
None - plan executed exactly as written.

## Issues Encountered
None

## Next Phase Readiness
- RBAC labs complete (labs 11-12)
- Ready for 03-05-PLAN.md: Scheduling scenarios (final phase 3 plan)
- All 12 labs now cover Pod failures, Networking, Storage, and RBAC domains

---
*Phase: 03-support-case-labs*
*Completed: 2026-01-12*
