# Solution: Lab 07 - Service Port Mismatch

## Root Cause

The Service `targetPort` is set to 8080, but the container (nginx) is listening on port 80. Even though the endpoints exist and have the correct pod IPs, traffic is being sent to the wrong port on the pod.

## Diagnosis Steps

1. **Check pods are running:**
   ```bash
   kubectl get pods -n lab-07
   ```
   Pods are Running.

2. **Check service exists:**
   ```bash
   kubectl get svc -n lab-07
   ```
   Service exists with ClusterIP.

3. **Check endpoints (KEY - they exist!):**
   ```bash
   kubectl get endpoints web-svc -n lab-07
   ```
   Shows IP addresses - endpoints exist! This is different from a selector mismatch.

4. **Test the service:**
   ```bash
   kubectl exec -n lab-07 deploy/web -- wget -q -O - --timeout=5 http://web-svc
   ```
   Connection refused!

5. **Test direct pod connection on port 80:**
   ```bash
   POD_IP=$(kubectl get pods -n lab-07 -l app=web -o jsonpath='{.items[0].status.podIP}')
   kubectl exec -n lab-07 deploy/web -- wget -q -O - --timeout=5 http://${POD_IP}:80
   ```
   This works! So nginx IS listening on port 80.

6. **Compare service and container ports:**
   ```bash
   # Service configuration
   kubectl describe svc web-svc -n lab-07 | grep -E "Port|TargetPort"
   ```
   Shows: `TargetPort: 8080/TCP`

   ```bash
   # Container port
   kubectl get pods -n lab-07 -l app=web -o jsonpath='{.items[0].spec.containers[0].ports[0].containerPort}'
   ```
   Shows: `80`

7. **Identify the mismatch:**
   - Service targetPort: 8080
   - Container listening on: 80
   - Traffic goes to 8080, but nothing is listening there!

## Fix

Edit the service to correct the targetPort:

```bash
kubectl edit svc web-svc -n lab-07
```

Change targetPort from 8080 to 80:
```yaml
spec:
  ports:
  - port: 80
    targetPort: 80  # Changed from 8080
```

Or use kubectl patch:
```bash
kubectl patch svc web-svc -n lab-07 --type='json' \
  -p='[{"op": "replace", "path": "/spec/ports/0/targetPort", "value": 80}]'
```

## Explanation

### Service Port vs TargetPort

- **port**: The port the Service listens on (ClusterIP:port)
- **targetPort**: The port on the pod that traffic is sent to

```
Client -> Service:80 (port) -> Pod:8080 (targetPort)
```

If targetPort doesn't match where the container is actually listening, you get "Connection refused".

### Why Endpoints Exist

Endpoints are created based on the **selector** matching pod labels, not port configuration. Kubernetes doesn't validate that the targetPort is actually open on the pod.

This means:
- Selector mismatch = no endpoints
- Port mismatch = endpoints exist, but connection refused

### Key Insight

**Endpoints existing does NOT mean the service will work!** You must also verify:
1. targetPort matches containerPort
2. Container is actually listening on that port
3. No NetworkPolicy blocking traffic

### Debugging Pattern

When service has endpoints but connections fail:
1. Test direct pod IP connection to verify app is running
2. Compare Service targetPort with container port
3. Check if there's a NetworkPolicy
4. Verify the protocol (TCP vs UDP)

## Verification

```bash
./verify.sh
```

Expected output: The verify script should exit with code 0 showing that the service is accessible.
