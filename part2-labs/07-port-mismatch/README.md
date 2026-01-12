# Lab 07: Service Port Mismatch - targetPort Wrong

## Support Ticket

**Priority:** High
**Reported:** 11:00 AM
**Reporter:** DevOps engineer

### Description

"I set up a new web service and the endpoints look fine - I can see the pod IPs there. But when I try to curl the service, I get 'Connection refused'. I've triple-checked the selector and it matches. The pods are running and healthy. What am I missing?"

### Initial Observations

- Pods are in Running state
- `kubectl get endpoints` shows addresses (not empty!)
- Service selector matches pod labels
- Direct curl to pod IP works, but curl to service fails

## Environment

- Cluster: kind (k8s-training)
- Namespace: lab-07
- Resources: deployment/web, service/web-svc

## Your Task

1. Investigate why the service returns "Connection refused"
2. Identify the port configuration issue
3. Fix the service
4. Verify the service is accessible

## Setup

```bash
./setup.sh
```

## Hints

<details>
<summary>Hint 1</summary>
Endpoints existing doesn't mean ports are correct. What port is the service targeting?
</details>

<details>
<summary>Hint 2</summary>
Compare the Service targetPort with the container's listening port (containerPort).
</details>

<details>
<summary>Hint 3</summary>
Use `kubectl describe svc` and `kubectl describe pod` to compare port configurations.
</details>

## Solution

See [SOLUTION.md](./SOLUTION.md) after attempting the lab.

## Teardown

```bash
./teardown.sh
```
