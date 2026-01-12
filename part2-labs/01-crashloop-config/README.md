# Lab 01: CrashLoopBackOff - Configuration Error

## Support Ticket

**Priority:** High
**Reported:** 9:15 AM
**Reporter:** Dev team lead

### Description

"We deployed our webapp this morning and it keeps restarting. The deployment went through fine but the pods never stay up. We need this fixed ASAP for our demo at noon."

### Initial Observations

- Deployment was applied without errors
- `kubectl get pods` shows pods restarting repeatedly
- No recent changes to the cluster

## Environment

- Cluster: kind (k8s-training)
- Namespace: lab-01
- Resources: deployment/webapp

## Your Task

1. Investigate why pods keep restarting
2. Identify the root cause
3. Fix the problem
4. Verify the application is running

## Setup

```bash
./setup.sh
```

## Hints

<details>
<summary>Hint 1</summary>
Start by checking the pod status: what state are the pods in?
</details>

<details>
<summary>Hint 2</summary>
For CrashLoopBackOff, the container is crashing. Check what the container logged before it crashed.
</details>

<details>
<summary>Hint 3</summary>
Use `kubectl logs --previous` to see logs from the last crashed container instance.
</details>

## Solution

See [SOLUTION.md](./SOLUTION.md) after attempting the lab.

## Teardown

```bash
./teardown.sh
```
