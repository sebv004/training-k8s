# Solution: Lab 06 - NetworkPolicy Blocking Frontend-to-Backend

## Root Cause

The NetworkPolicy on the backend only allows ingress from pods with label `app: api`, but the frontend pods have label `app: frontend`. The label mismatch causes the frontend traffic to be blocked.

## Diagnosis Steps

1. **Check that pods are running:**
   ```bash
   kubectl get pods -n lab-06
   ```
   Both frontend and backend pods are Running.

2. **Test connectivity from frontend:**
   ```bash
   kubectl exec -n lab-06 deploy/frontend -- wget -q -O - --timeout=5 http://backend-svc
   ```
   Timeout! Connection is blocked.

3. **Check for NetworkPolicies:**
   ```bash
   kubectl get networkpolicy -n lab-06
   ```
   Found: `backend-policy`

4. **Examine the NetworkPolicy:**
   ```bash
   kubectl describe networkpolicy backend-policy -n lab-06
   ```
   Shows ingress is allowed from pods matching `app=api`.

5. **Check frontend pod labels:**
   ```bash
   kubectl get pods -n lab-06 -l app=frontend --show-labels
   ```
   Frontend has `app=frontend`, not `app=api`.

6. **Identify the mismatch:**
   - NetworkPolicy allows: `app=api`
   - Frontend has: `app=frontend`
   - Traffic is blocked because labels don't match!

## Fix

**Option 1: Update the NetworkPolicy to allow frontend**

```bash
kubectl edit networkpolicy backend-policy -n lab-06
```

Add the frontend label to the ingress rules:
```yaml
spec:
  podSelector:
    matchLabels:
      app: backend
  policyTypes:
  - Ingress
  ingress:
  - from:
    - podSelector:
        matchLabels:
          app: api
    - podSelector:
        matchLabels:
          app: frontend
    ports:
    - protocol: TCP
      port: 80
```

**Option 2: Apply a complete fixed policy**

```bash
kubectl apply -n lab-06 -f - <<EOF
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: backend-policy
spec:
  podSelector:
    matchLabels:
      app: backend
  policyTypes:
  - Ingress
  ingress:
  - from:
    - podSelector:
        matchLabels:
          app: api
    - podSelector:
        matchLabels:
          app: frontend
    ports:
    - protocol: TCP
      port: 80
EOF
```

## Explanation

### How NetworkPolicy Ingress Works

NetworkPolicy ingress rules are a whitelist - only traffic that matches a rule is allowed. The `from` field specifies which sources can send traffic to the selected pods.

When using `podSelector` in the `from` field:
- It matches pods based on their labels
- Only pods with matching labels can connect
- Multiple `from` entries are OR'd together (any match allows traffic)

### Common Mistakes

1. **Forgetting to add new services to the policy** - When a new service (like frontend) needs backend access, the policy must be updated
2. **Label typos** - Easy to mistype labels like `api` vs `apis`
3. **Assuming default allow** - Without NetworkPolicy, traffic is allowed. With a policy, only matching traffic is allowed

### Best Practice

Document which services need to communicate with each other, and ensure NetworkPolicies are updated when adding new connections to the architecture.

## Verification

```bash
./verify.sh
```

Expected output: The verify script should exit with code 0 showing that the frontend can reach the backend.
