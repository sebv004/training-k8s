# Solution: Lab 00 - Sanity Check

## Root Cause
The deployment was created with `replicas: 0`, which means no pods are scheduled to run.

## Diagnosis Steps
1. Check the deployment status:
   ```bash
   kubectl get deployment sanity-check -n lab-00
   ```
   Output shows `0/0` for READY, indicating 0 desired and 0 ready replicas.

2. Describe the deployment to see the spec:
   ```bash
   kubectl describe deployment sanity-check -n lab-00
   ```
   Look at the `Replicas` field in the output.

3. Check for pods (there should be none):
   ```bash
   kubectl get pods -n lab-00
   ```

## Fix
Scale the deployment to have at least 1 replica:

```bash
kubectl scale deployment sanity-check --replicas=1 -n lab-00
```

Or edit the deployment directly:
```bash
kubectl edit deployment sanity-check -n lab-00
# Change spec.replicas from 0 to 1
```

## Explanation
A deployment with `replicas: 0` is valid in Kubernetes - it represents a deployment that is "paused" or "scaled down". This is sometimes done intentionally to:
- Save resources when an application is not needed
- Prepare a deployment without running it yet
- Scale down during maintenance windows

In this case, the deployment was accidentally created with 0 replicas, which is why no pods were running.

## Verification
```bash
./verify.sh
```

Expected output: The verify script should exit with code 0 and show "Lab 00 PASSED!"
