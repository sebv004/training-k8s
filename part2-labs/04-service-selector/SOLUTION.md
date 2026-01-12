# Solution: Lab 04 - Service Selector Mismatch

## Root Cause

The Service selector (`tier: web`) doesn't match the Pod labels (`tier: api`). This causes the Service to have no endpoints, making it unreachable.

## Diagnosis Steps

1. **Check if pods are running:**
   ```bash
   kubectl get pods -n lab-04
   ```
   Output shows pods are Running - so the issue isn't with the pods themselves.

2. **Check the service:**
   ```bash
   kubectl get svc -n lab-04
   ```
   Service exists with a ClusterIP.

3. **Check endpoints (KEY STEP):**
   ```bash
   kubectl get endpoints backend-svc -n lab-04
   ```
   Output: `backend-svc   <none>` - NO ENDPOINTS! This is the smoking gun.

4. **Compare selector and labels:**
   ```bash
   # See what the service is selecting
   kubectl describe svc backend-svc -n lab-04 | grep Selector
   ```
   Output: `Selector: app=backend,tier=web`

   ```bash
   # See what labels the pods have
   kubectl get pods -n lab-04 --show-labels
   ```
   Output shows: `app=backend,tier=api`

5. **Identify the mismatch:**
   - Service selector: `tier=web`
   - Pod labels: `tier=api`
   - The `tier` label doesn't match!

## Fix

Edit the service to correct the selector:

```bash
kubectl edit svc backend-svc -n lab-04
```

Change the selector from:
```yaml
selector:
  app: backend
  tier: web
```

To:
```yaml
selector:
  app: backend
  tier: api
```

Alternatively, use kubectl patch:
```bash
kubectl patch svc backend-svc -n lab-04 --type='json' \
  -p='[{"op": "replace", "path": "/spec/selector/tier", "value": "api"}]'
```

## Explanation

Kubernetes Services use label selectors to find which pods should receive traffic. When you create a Service, it creates an Endpoints object that lists all pod IPs matching the selector.

If no pods match the selector, the Endpoints object has no addresses, and any traffic to the Service will timeout (there's nowhere to route it).

### Key Debugging Pattern

When a Service isn't working:
1. **Check endpoints first** - `kubectl get endpoints <service>`
2. If no endpoints, compare Service selector with Pod labels
3. Remember that ALL selector labels must match (it's an AND operation)

### Common Causes of Selector Mismatch

- Typos in labels
- Copy-paste errors from other manifests
- Forgetting to update selector when changing pod labels
- Using different label conventions in deployment vs service

## Verification

```bash
./verify.sh
```

Expected output: The verify script should exit with code 0 and show that endpoints exist and the service is reachable.
