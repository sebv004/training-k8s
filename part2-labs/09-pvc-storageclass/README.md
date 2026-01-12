# Lab 09: PVC Pending - Wrong StorageClass

## Support Ticket

**Priority:** High
**Reported:** 2:45 PM
**Reporter:** Database team

### Description

"Database deployment not starting. We're trying to deploy a new PostgreSQL instance but it's been pending for 30 minutes. Our yaml files worked fine in the other cluster."

### Initial Observations

- Deployment was applied without errors
- `kubectl get pods` shows pods stuck in Pending
- Nothing obvious in pod describe events

## Environment

- Cluster: kind (k8s-training)
- Namespace: lab-09
- Resources: pvc/db-storage, deployment/database

## Your Task

1. Investigate why the database deployment won't start
2. Identify the root cause
3. Fix the problem
4. Verify the database is running

## Setup

```bash
./setup.sh
```

## Hints

<details>
<summary>Hint 1</summary>
Pods Pending with volume issues - check the PVC first.
</details>

<details>
<summary>Hint 2</summary>
Use `kubectl describe pvc` and look at the Events section carefully.
</details>

<details>
<summary>Hint 3</summary>
What StorageClass does the PVC request? Does that StorageClass exist in this cluster?
</details>

## Solution

See [SOLUTION.md](./SOLUTION.md) after attempting the lab.

## Teardown

```bash
./teardown.sh
```
