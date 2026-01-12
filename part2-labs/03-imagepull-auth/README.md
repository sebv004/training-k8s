# Lab 03: ImagePullBackOff - Registry Authentication

## Support Ticket

**Priority:** Critical
**Reported:** 10:00 AM
**Reporter:** DevOps lead

### Description

"Deployment stuck. Pods won't start at all. We just migrated to using our private container registry and now nothing works. We need to ship this feature today."

### Initial Observations

- Deployment applied successfully (no errors from kubectl)
- Pods show pending or error state
- This worked before we switched registries

## Environment

- Cluster: kind (k8s-training)
- Namespace: lab-03
- Resources: deployment/private-app

## Your Task

1. Investigate why pods won't start
2. Identify the root cause
3. Fix the problem
4. Verify pods are running

## Setup

```bash
./setup.sh
```

## Hints

<details>
<summary>Hint 1</summary>
Pods not starting could be many things. What state exactly are the pods in?
</details>

<details>
<summary>Hint 2</summary>
Use `kubectl describe pod` to see events. What's happening when Kubernetes tries to start the pod?
</details>

<details>
<summary>Hint 3</summary>
Look at the image being used. Is it from a public or private registry? What would a private registry need?
</details>

## Solution

See [SOLUTION.md](./SOLUTION.md) after attempting the lab.

## Teardown

```bash
./teardown.sh
```
