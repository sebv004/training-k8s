# Lab 04: Service Selector Mismatch - No Endpoints

## Support Ticket

**Priority:** High
**Reported:** 10:30 AM
**Reporter:** Backend team

### Description

"We deployed the backend service but can't reach it from other pods. Curl to the service just hangs and eventually times out. The pods are running fine and we can exec into them, but the service doesn't work."

### Initial Observations

- Deployment applied successfully
- `kubectl get pods` shows pods in Running state
- `kubectl get svc` shows the service exists
- Curling the service from other pods times out

## Environment

- Cluster: kind (k8s-training)
- Namespace: lab-04
- Resources: deployment/backend, service/backend-svc

## Your Task

1. Investigate why the service is not reachable
2. Identify the root cause
3. Fix the problem
4. Verify connectivity to the service

## Setup

```bash
./setup.sh
```

## Hints

<details>
<summary>Hint 1</summary>
When a Service doesn't work, always check if it has endpoints. Use `kubectl get endpoints`.
</details>

<details>
<summary>Hint 2</summary>
Compare the Service selector with the Pod labels. They must match exactly.
</details>

<details>
<summary>Hint 3</summary>
Use `kubectl get pods --show-labels` to see pod labels and `kubectl describe svc` to see the selector.
</details>

## Solution

See [SOLUTION.md](./SOLUTION.md) after attempting the lab.

## Teardown

```bash
./teardown.sh
```
