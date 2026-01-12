# Phase 3 Plan 01: Pod Failure Labs Summary

**3 pod failure troubleshooting labs covering CrashLoopBackOff (config and OOM) and ImagePullBackOff scenarios**

## Performance

- **Duration:** 4 min
- **Started:** 2026-01-12T13:42:00Z
- **Completed:** 2026-01-12T13:46:00Z
- **Tasks:** 3
- **Files modified:** 18

## Accomplishments

- Created lab 01-crashloop-config: missing environment variable causes app to crash
- Created lab 02-crashloop-oom: memory limit too low triggers OOMKilled (exit code 137)
- Created lab 03-imagepull-auth: private registry reference without imagePullSecrets

## Files Created/Modified

- `part2-labs/01-crashloop-config/README.md` - Support ticket scenario for config crash
- `part2-labs/01-crashloop-config/setup.sh` - Creates broken deployment missing DATABASE_URL
- `part2-labs/01-crashloop-config/teardown.sh` - Cleanup script
- `part2-labs/01-crashloop-config/verify.sh` - Checks deployment has ready replicas
- `part2-labs/01-crashloop-config/SOLUTION.md` - Diagnosis with kubectl logs --previous
- `part2-labs/01-crashloop-config/manifests/deployment.yaml` - Busybox requiring env var
- `part2-labs/02-crashloop-oom/README.md` - Support ticket scenario for OOM crash
- `part2-labs/02-crashloop-oom/setup.sh` - Creates deployment with 10Mi memory limit
- `part2-labs/02-crashloop-oom/teardown.sh` - Cleanup script
- `part2-labs/02-crashloop-oom/verify.sh` - Checks deployment has ready replicas
- `part2-labs/02-crashloop-oom/SOLUTION.md` - Diagnosis explaining exit code 137
- `part2-labs/02-crashloop-oom/manifests/deployment.yaml` - Container that exceeds memory limit
- `part2-labs/03-imagepull-auth/README.md` - Support ticket scenario for ImagePull failure
- `part2-labs/03-imagepull-auth/setup.sh` - Creates deployment with private registry image
- `part2-labs/03-imagepull-auth/teardown.sh` - Cleanup script
- `part2-labs/03-imagepull-auth/verify.sh` - Checks deployment has ready replicas
- `part2-labs/03-imagepull-auth/SOLUTION.md` - Diagnosis explaining imagePullSecrets
- `part2-labs/03-imagepull-auth/manifests/deployment.yaml` - References private-registry.example.com

## Decisions Made

None - followed plan as specified

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered

None

## Next Phase Readiness

- Pod failure labs complete (3 of 15 total scenarios)
- Ready for 03-02-PLAN.md (networking scenarios)
- Lab framework working well with new labs

---
*Phase: 03-support-case-labs*
*Completed: 2026-01-12*
