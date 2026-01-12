# Lab 08: PVC Pending - No Matching PV

## Support Ticket

**Priority:** High
**Reported:** 10:30 AM
**Reporter:** Platform team

### Description

"New deployment stuck, pods won't start. We're trying to deploy a new data processing app but something about volumes is blocking it. Pods have been pending for 20 minutes."

### Initial Observations

- Deployment was applied without errors
- `kubectl get pods` shows pods in Pending state
- Pod events mention volume issues

## Environment

- Cluster: kind (k8s-training)
- Namespace: lab-08
- Resources: pvc/data-claim, deployment/app

## Your Task

1. Investigate why pods are stuck in Pending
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
When pods are Pending due to volumes, start by checking the PVC status.
</details>

<details>
<summary>Hint 2</summary>
Use `kubectl describe pvc` to see why the PVC is not being bound.
</details>

<details>
<summary>Hint 3</summary>
Check what StorageClass is being requested. An empty storageClassName means static provisioning is expected.
</details>

## Solution

See [SOLUTION.md](./SOLUTION.md) after attempting the lab.

## Teardown

```bash
./teardown.sh
```
