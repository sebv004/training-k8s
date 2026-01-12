# Jobs and CronJobs

Workload resources for batch processing and scheduled tasks.

## Jobs

Run pods to completion. Unlike Deployments, Jobs terminate after success.

### Basic Job

```yaml
apiVersion: batch/v1
kind: Job
metadata:
  name: data-migration
spec:
  template:
    spec:
      containers:
      - name: migrate
        image: migration-tool
        command: ["./migrate.sh"]
      restartPolicy: Never  # Required: Never or OnFailure
  backoffLimit: 4
```

### Job Completion Modes

#### Single Completion (Default)

```yaml
spec:
  completions: 1  # Default
  parallelism: 1  # Default
```

One pod runs to completion.

#### Fixed Completions

```yaml
spec:
  completions: 5   # Total successful completions needed
  parallelism: 2   # Max pods running simultaneously
```

Runs pods until 5 total complete successfully. At most 2 running at once.

#### Work Queue (Indexed Job)

```yaml
spec:
  completions: 5
  parallelism: 5
  completionMode: Indexed  # Each pod gets JOB_COMPLETION_INDEX env var
```

Each pod processes a specific index. Pods receive `JOB_COMPLETION_INDEX` (0 to completions-1).

### Parallelism Patterns

| completions | parallelism | Behavior |
|-------------|-------------|----------|
| 1 | 1 | Single pod, one completion |
| 5 | 1 | Sequential: 5 pods, one at a time |
| 5 | 5 | Parallel: up to 5 pods simultaneously |
| 5 | 2 | Parallel with limit: 2 pods at a time until 5 complete |
| nil | 3 | Work queue: 3 pods run until one succeeds and exits |

### Failure Handling

```yaml
spec:
  backoffLimit: 6          # Default: 6 retries before job fails
  activeDeadlineSeconds: 100  # Job timeout (includes retries)
```

**Pod restartPolicy matters:**
- `Never`: New pod created on failure (counts toward backoffLimit)
- `OnFailure`: Same pod restarted (container restarts count toward backoffLimit)

### Pod Failure Policy (Kubernetes 1.26+)

```yaml
spec:
  podFailurePolicy:
    rules:
    - action: FailJob
      onExitCodes:
        containerName: main
        operator: In
        values: [42]  # Specific exit code means unrecoverable
    - action: Ignore
      onPodConditions:
      - type: DisruptionTarget  # Don't count preemption as failure
```

### TTL After Finished

```yaml
spec:
  ttlSecondsAfterFinished: 100  # Auto-delete 100s after completion
```

Automatically cleans up completed/failed Jobs.

## CronJobs

Schedule Jobs to run periodically.

### CronJob Spec

```yaml
apiVersion: batch/v1
kind: CronJob
metadata:
  name: backup
spec:
  schedule: "0 2 * * *"  # Daily at 2 AM
  jobTemplate:
    spec:
      template:
        spec:
          containers:
          - name: backup
            image: backup-tool
            command: ["./backup.sh"]
          restartPolicy: OnFailure
  concurrencyPolicy: Forbid
  successfulJobsHistoryLimit: 3
  failedJobsHistoryLimit: 1
```

### Cron Schedule Format

```
┌───────────── minute (0 - 59)
│ ┌───────────── hour (0 - 23)
│ │ ┌───────────── day of month (1 - 31)
│ │ │ ┌───────────── month (1 - 12)
│ │ │ │ ┌───────────── day of week (0 - 6, Sun = 0)
│ │ │ │ │
* * * * *
```

| Schedule | Description |
|----------|-------------|
| `*/15 * * * *` | Every 15 minutes |
| `0 * * * *` | Every hour |
| `0 0 * * *` | Daily at midnight |
| `0 2 * * 0` | Weekly on Sunday at 2 AM |
| `0 0 1 * *` | Monthly on the 1st at midnight |
| `0 0 1 1 *` | Yearly on Jan 1st at midnight |

### Concurrency Policy

```yaml
spec:
  concurrencyPolicy: Allow    # Default: concurrent jobs allowed
  # concurrencyPolicy: Forbid  # Skip if previous still running
  # concurrencyPolicy: Replace # Kill previous, start new
```

| Policy | Behavior |
|--------|----------|
| `Allow` | Jobs can run concurrently (default) |
| `Forbid` | Skip new job if previous not finished |
| `Replace` | Terminate running job, start new one |

### Job History

```yaml
spec:
  successfulJobsHistoryLimit: 3  # Default: keep 3 successful
  failedJobsHistoryLimit: 1      # Default: keep 1 failed
```

### Starting Deadline

```yaml
spec:
  startingDeadlineSeconds: 200  # Must start within 200s of scheduled time
```

If job can't start within deadline (e.g., controller was down), it's skipped. Useful for time-sensitive jobs.

### Suspend

```yaml
spec:
  suspend: true  # Temporarily disable scheduling
```

Existing jobs continue, new ones won't be created until `suspend: false`.

## Interview Questions

**Q: What's the difference between restartPolicy Never and OnFailure for Jobs?**
> `Never`: Creates new pod on failure. `OnFailure`: Restarts same pod. Both count toward backoffLimit, but `OnFailure` is more efficient for quick retries.

**Q: How do you ensure only one instance of a CronJob runs at a time?**
> Set `concurrencyPolicy: Forbid`. New jobs are skipped if previous is still running.

**Q: What happens if the CronJob controller is down when a job should run?**
> Depends on `startingDeadlineSeconds`. If set and deadline passes, job is skipped. If not set and controller comes back, missed jobs may run (up to 100 missed schedules).

**Q: How do you run a one-time job from command line?**
> `kubectl create job test --image=busybox -- /bin/sh -c "echo hello"`

**Q: What does parallelism without completions mean?**
> Work queue pattern. Jobs run until one pod succeeds without replacement. Good for consuming from a shared queue.

**Q: How do you debug a failed Job?**
> Check job events, then pod logs. Jobs keep failed pods (respecting `failedJobsHistoryLimit`) for debugging.

## Essential Commands

```bash
# Create job imperatively
kubectl create job test --image=busybox -- /bin/sh -c "echo hello"
kubectl create job test --from=cronjob/backup  # Create job from cronjob

# Job management
kubectl get jobs
kubectl describe job data-migration
kubectl logs job/data-migration
kubectl delete job data-migration

# CronJob management
kubectl create cronjob backup --image=backup --schedule="0 2 * * *" -- /backup.sh
kubectl get cronjobs
kubectl describe cronjob backup

# Trigger manual run
kubectl create job backup-manual --from=cronjob/backup

# Suspend/resume
kubectl patch cronjob backup -p '{"spec":{"suspend":true}}'
kubectl patch cronjob backup -p '{"spec":{"suspend":false}}'

# View job pods
kubectl get pods -l job-name=data-migration
kubectl logs -l job-name=data-migration
```

## Common Pitfalls

1. **Missing restartPolicy**: Jobs require `Never` or `OnFailure`, not `Always`
2. **No backoffLimit**: Default is 6, which may be too many or too few
3. **CronJob timezone**: Uses controller's timezone (usually UTC). Plan accordingly.
4. **concurrencyPolicy: Allow**: Can overwhelm systems if jobs take longer than schedule interval
5. **Missing ttlSecondsAfterFinished**: Completed jobs accumulate, filling etcd
6. **Large parallelism**: Can exhaust cluster resources or external services
7. **Indexed jobs without handling**: Pods must use JOB_COMPLETION_INDEX correctly
8. **startingDeadlineSeconds too short**: Jobs missed during brief controller restarts
9. **Cron expression mistakes**: Wrong field order is common (minute first, not second)
10. **Forgetting failed job pods**: They remain for debugging but consume resources

## Patterns

### Work Queue Pattern

```yaml
apiVersion: batch/v1
kind: Job
metadata:
  name: queue-worker
spec:
  parallelism: 3
  # No completions set
  template:
    spec:
      containers:
      - name: worker
        image: queue-processor
        # Each pod processes items from shared queue
        # Exits 0 when queue empty
      restartPolicy: Never
```

### Indexed Job Pattern

```yaml
apiVersion: batch/v1
kind: Job
metadata:
  name: indexed-job
spec:
  completions: 10
  parallelism: 3
  completionMode: Indexed
  template:
    spec:
      containers:
      - name: worker
        image: processor
        command: ["./process.sh"]
        # JOB_COMPLETION_INDEX env var available (0-9)
      restartPolicy: Never
```

### Cleanup Job

```yaml
apiVersion: batch/v1
kind: Job
metadata:
  name: cleanup
spec:
  ttlSecondsAfterFinished: 60  # Delete job 60s after completion
  template:
    spec:
      containers:
      - name: cleanup
        image: cleanup-tool
      restartPolicy: Never
```
