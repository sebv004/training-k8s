# Phase 5 Plan 01: Control Plane Labs Summary

**2 control plane troubleshooting labs (16-17): scheduler manifest typo and etcd data-dir misconfiguration**

## Performance

- **Duration:** 4 min
- **Started:** 2026-01-14T09:50:02Z
- **Completed:** 2026-01-14T09:54:18Z
- **Tasks:** 2
- **Files modified:** 10

## Accomplishments

- Lab 16: Scheduler static pod manifest error (image typo causes pending pods)
- Lab 17: etcd failure via invalid data-dir (API server becomes unresponsive)
- Both labs teach docker exec, crictl, and static pod manifest debugging

## Files Created/Modified

- `part2-labs/16-scheduler-manifest/README.md` - Pending pods scenario with hints
- `part2-labs/16-scheduler-manifest/setup.sh` - Breaks scheduler via image typo
- `part2-labs/16-scheduler-manifest/teardown.sh` - Restores from backup
- `part2-labs/16-scheduler-manifest/verify.sh` - Checks scheduler running
- `part2-labs/16-scheduler-manifest/SOLUTION.md` - Static pod debugging walkthrough
- `part2-labs/17-etcd-failure/README.md` - Unresponsive cluster scenario
- `part2-labs/17-etcd-failure/setup.sh` - Breaks etcd via invalid data-dir
- `part2-labs/17-etcd-failure/teardown.sh` - Restores from backup
- `part2-labs/17-etcd-failure/verify.sh` - Checks etcd and kubectl working
- `part2-labs/17-etcd-failure/SOLUTION.md` - Debugging when kubectl unavailable

## Decisions Made

None - followed plan as specified.

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered

None.

## Next Phase Readiness

- Ready for 05-02-PLAN.md (Node & Network Labs: labs 18-20)
- Control plane debugging patterns established for reference

---
*Phase: 05-advanced-infrastructure-labs*
*Completed: 2026-01-14*
