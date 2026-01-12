# Lab 06: NetworkPolicy Blocking Frontend-to-Backend

## Support Ticket

**Priority:** High
**Reported:** 4:15 PM
**Reporter:** Frontend team

### Description

"The frontend was working fine yesterday, but today it can't connect to the backend API. We're getting connection timeouts when trying to reach the backend service. The backend team says their pods are running and they can test the backend directly. We haven't changed anything on our side."

### Additional Info from Backend Team

"We added a NetworkPolicy yesterday to secure the backend - it should only allow traffic from the API gateway. But the frontend team says they need access too."

## Environment

- Cluster: kind (k8s-training)
- Namespace: lab-06
- Resources: deployment/frontend, deployment/backend, service/backend-svc, networkpolicy/backend-policy

## Your Task

1. Investigate why frontend can't reach backend
2. Analyze the NetworkPolicy
3. Fix the policy to allow frontend access
4. Verify frontend can connect to backend

## Setup

```bash
./setup.sh
```

## Hints

<details>
<summary>Hint 1</summary>
NetworkPolicy ingress rules filter incoming connections. Check what the policy allows.
</details>

<details>
<summary>Hint 2</summary>
Compare the NetworkPolicy's ingress.from selector with the frontend pod labels.
</details>

<details>
<summary>Hint 3</summary>
Use `kubectl get pods --show-labels` and `kubectl describe networkpolicy` to compare labels.
</details>

## Solution

See [SOLUTION.md](./SOLUTION.md) after attempting the lab.

## Teardown

```bash
./teardown.sh
```
