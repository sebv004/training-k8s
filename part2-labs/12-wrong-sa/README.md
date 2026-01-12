# Lab 12: Wrong ServiceAccount

## Scenario
**Support Ticket**: "API access not working despite RBAC being configured"

The development team set up RBAC for their API client application. They created a ServiceAccount with the necessary permissions, but the application still gets "forbidden" errors when trying to access the Kubernetes API.

**Customer Report**: "We set up the ServiceAccount with proper permissions and verified the Role and RoleBinding are correct, but our app still gets forbidden errors. The RBAC looks fine to us!"

## Environment
- Cluster: kind (k8s-training)
- Namespace: lab-12
- Resources:
  - `serviceaccount/api-sa`
  - `role/api-role`
  - `rolebinding/api-binding`
  - `deployment/api-client`

## Your Task
1. Diagnose why the pod cannot access the API despite RBAC being configured
2. Identify the mismatch between the pod and the RBAC configuration
3. Fix the problem
4. Verify the API client can now list pods

## Setup
```bash
./setup.sh
```

## Hints
<details>
<summary>Hint 1</summary>
RBAC configuration can be correct, but what if the pod isn't using the right ServiceAccount?
</details>

<details>
<summary>Hint 2</summary>
Check which ServiceAccount the pod is actually using:
```bash
kubectl get pod -n lab-12 -l app=api-client -o jsonpath='{.items[0].spec.serviceAccountName}'
```
</details>

<details>
<summary>Hint 3</summary>
The deployment might be missing the `serviceAccountName` field or have a typo in it. Check the deployment spec.
</details>

## Solution
See [SOLUTION.md](./SOLUTION.md) after attempting the lab.

## Teardown
```bash
./teardown.sh
```
