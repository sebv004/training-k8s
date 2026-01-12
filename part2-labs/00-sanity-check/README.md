# Lab 00: Sanity Check

## Scenario
A deployment has been created but there are no pods running. The customer reports that they deployed their application but nothing seems to be happening.

## Environment
- Cluster: kind (k8s-training)
- Namespace: lab-00
- Resources: Deployment (sanity-check)

## Your Task
1. Diagnose why there are no pods
2. Identify the root cause
3. Fix the problem
4. Verify the fix

## Setup
```bash
./setup.sh
```

## Hints
<details>
<summary>Hint 1</summary>
Check the deployment status with: kubectl get deployment -n lab-00
</details>

<details>
<summary>Hint 2</summary>
Look at the replica count in the deployment spec.
</details>

## Solution
See [SOLUTION.md](./SOLUTION.md) after attempting the lab.

## Teardown
```bash
./teardown.sh
```
