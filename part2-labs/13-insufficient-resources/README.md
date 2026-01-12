# Lab 13: Insufficient Resources

## Support Ticket

**Priority:** High
**Reported:** 2:30 PM
**Reporter:** Platform team

### Description

"We just deployed a new data processing service and it's stuck in Pending. The deployment went through without errors but the pods won't start. We've been waiting 20 minutes and nothing is happening. Is there something wrong with the cluster?"

### Initial Observations

- Deployment was applied without errors
- `kubectl get pods` shows pods in Pending state
- No obvious error messages during deployment
- Other workloads in the cluster are running fine

## Environment

- Cluster: kind (k8s-training)
- Namespace: lab-13
- Resources: deployment/resource-hungry

## Your Task

1. Investigate why the pod is stuck in Pending
2. Identify the root cause
3. Fix the problem
4. Verify the application starts running

## Setup

```bash
./setup.sh
```

## Hints

<details>
<summary>Hint 1</summary>
A pod in Pending state means the scheduler couldn't find a suitable node. Use `kubectl describe pod` to see why.
</details>

<details>
<summary>Hint 2</summary>
Look at the Events section in the pod description. The scheduler will tell you why it couldn't place the pod.
</details>

<details>
<summary>Hint 3</summary>
Compare what the pod is requesting with what the nodes can provide. Use `kubectl describe node` to see node capacity and allocatable resources.
</details>

## Solution

See [SOLUTION.md](./SOLUTION.md) after attempting the lab.

## Teardown

```bash
./teardown.sh
```
