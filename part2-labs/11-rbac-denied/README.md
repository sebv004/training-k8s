# Lab 11: RBAC Permission Denied

## Scenario
**Support Ticket**: "Monitoring sidecar showing permission errors"

The operations team deployed a monitoring application that needs to list pods in its namespace. The application is running, but the logs show "forbidden" errors whenever it tries to access the Kubernetes API.

**Customer Report**: "We created a ServiceAccount for our monitoring app, but it keeps getting 'forbidden: User system:serviceaccount:lab-11:monitor-sa cannot list resource pods' errors in the logs."

## Environment
- Cluster: kind (k8s-training)
- Namespace: lab-11
- Resources:
  - `serviceaccount/monitor-sa`
  - `deployment/app-with-monitor`

## Your Task
1. Diagnose why the pod cannot list pods
2. Identify what RBAC resources are missing
3. Fix the permission issue
4. Verify the monitoring app can now list pods

## Setup
```bash
./setup.sh
```

## Hints
<details>
<summary>Hint 1</summary>
Check what the ServiceAccount can do:
```bash
kubectl auth can-i list pods --as=system:serviceaccount:lab-11:monitor-sa -n lab-11
```
</details>

<details>
<summary>Hint 2</summary>
ServiceAccounts need a Role and RoleBinding to have permissions. Check if they exist:
```bash
kubectl get roles,rolebindings -n lab-11
```
</details>

<details>
<summary>Hint 3</summary>
You need to create a Role that allows listing pods, and a RoleBinding that binds that Role to the ServiceAccount.
</details>

## Solution
See [SOLUTION.md](./SOLUTION.md) after attempting the lab.

## Teardown
```bash
./teardown.sh
```
