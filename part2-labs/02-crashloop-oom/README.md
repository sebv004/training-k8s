# Lab 02: CrashLoopBackOff - OOMKilled

## Support Ticket

**Priority:** High
**Reported:** 2:30 PM
**Reporter:** Platform engineer

### Description

"Our new memory-app deployment keeps crashing. It starts up fine but dies after a few seconds. We've been trying to figure this out for an hour. The app worked fine in our local Docker environment."

### Initial Observations

- Pod starts and runs briefly before crashing
- No obvious errors in the initial startup
- Same image works locally with Docker

## Environment

- Cluster: kind (k8s-training)
- Namespace: lab-02
- Resources: deployment/memory-app

## Your Task

1. Investigate why pods crash shortly after starting
2. Identify the root cause
3. Fix the problem
4. Verify the application stays running

## Setup

```bash
./setup.sh
```

## Hints

<details>
<summary>Hint 1</summary>
The pod starts successfully but crashes. Check the pod's termination reason.
</details>

<details>
<summary>Hint 2</summary>
Use `kubectl describe pod` and look for "Last State" - what's the reason and exit code?
</details>

<details>
<summary>Hint 3</summary>
Exit code 137 has a special meaning. 137 = 128 + 9. Signal 9 is SIGKILL.
</details>

## Solution

See [SOLUTION.md](./SOLUTION.md) after attempting the lab.

## Teardown

```bash
./teardown.sh
```
