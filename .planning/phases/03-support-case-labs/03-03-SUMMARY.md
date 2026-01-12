# Phase 3 Plan 3: Storage Scenarios Summary

**3 storage troubleshooting labs: PVC pending (no PV), PVC pending (wrong StorageClass), and volume mount subPath mismatch**

## Performance

- **Duration:** 4 min
- **Started:** 2026-01-12T13:45:57Z
- **Completed:** 2026-01-12T13:50:32Z
- **Tasks:** 3
- **Files modified:** 21

## Accomplishments

- Created lab 08-pvc-no-pv: PVC pending due to empty storageClassName (static provisioning without matching PV)
- Created lab 09-pvc-storageclass: PVC pending due to non-existent StorageClass ("fast-ssd")
- Created lab 10-volume-mount: Pod crashes due to wrong subPath in ConfigMap volume mount

## Files Created/Modified

- `part2-labs/08-pvc-no-pv/README.md` - Support ticket format for PVC no-PV scenario
- `part2-labs/08-pvc-no-pv/manifests/pvc.yaml` - PVC with storageClassName: "" (static provisioning)
- `part2-labs/08-pvc-no-pv/manifests/deployment.yaml` - Deployment mounting the PVC
- `part2-labs/08-pvc-no-pv/setup.sh` - Creates namespace and applies broken manifests
- `part2-labs/08-pvc-no-pv/teardown.sh` - Cleans up namespace and any created PVs
- `part2-labs/08-pvc-no-pv/verify.sh` - Checks PVC Bound and pod Running
- `part2-labs/08-pvc-no-pv/SOLUTION.md` - Diagnosis and fix (create PV or use dynamic provisioning)
- `part2-labs/09-pvc-storageclass/README.md` - Support ticket for wrong StorageClass scenario
- `part2-labs/09-pvc-storageclass/manifests/pvc.yaml` - PVC requesting non-existent "fast-ssd" class
- `part2-labs/09-pvc-storageclass/manifests/deployment.yaml` - Deployment mounting the PVC
- `part2-labs/09-pvc-storageclass/setup.sh` - Creates namespace and applies broken manifests
- `part2-labs/09-pvc-storageclass/teardown.sh` - Cleans up namespace
- `part2-labs/09-pvc-storageclass/verify.sh` - Checks PVC Bound and pod Running
- `part2-labs/09-pvc-storageclass/SOLUTION.md` - Diagnosis and fix (use existing StorageClass)
- `part2-labs/10-volume-mount/README.md` - Support ticket for config file not found scenario
- `part2-labs/10-volume-mount/manifests/configmap.yaml` - ConfigMap with key "config.yaml"
- `part2-labs/10-volume-mount/manifests/deployment.yaml` - Deployment with wrong subPath "configuration.yaml"
- `part2-labs/10-volume-mount/setup.sh` - Creates namespace and applies broken manifests
- `part2-labs/10-volume-mount/teardown.sh` - Cleans up namespace
- `part2-labs/10-volume-mount/verify.sh` - Checks pod Running and config file has content
- `part2-labs/10-volume-mount/SOLUTION.md` - Diagnosis and fix (correct subPath to match ConfigMap key)

## Decisions Made

None - followed plan as specified

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered

None

## Next Phase Readiness

- Storage labs complete (labs 08-10)
- Ready for 03-04-PLAN.md (RBAC scenarios)
- Total labs so far: 11 (00-10)

---
*Phase: 03-support-case-labs*
*Completed: 2026-01-12*
