# Pod Failure States

## Overview

Understanding pod failure states is critical for CKA troubleshooting. Each state has specific causes and solutions.

| State | Meaning | Common Cause |
|-------|---------|--------------|
| **Pending** | Not yet scheduled or image pulling | Resource constraints, missing PV, image issues |
| **CrashLoopBackOff** | Container keeps crashing | Application error, misconfiguration, probe failures |
| **ImagePullBackOff** | Cannot pull container image | Wrong image name, missing credentials, network issues |
| **CreateContainerConfigError** | Container config invalid | Missing ConfigMap, Secret, or ServiceAccount |
| **OOMKilled** | Out of memory | Memory limit too low, memory leak |
| **Error** | Container exited with error | Application crash, startup failure |
| **Evicted** | Pod removed from node | Node resource pressure |

## Pending State

### Symptoms

```bash
kubectl get pods
NAME    READY   STATUS    RESTARTS   AGE
nginx   0/1     Pending   0          5m
```

### Diagnosis

```bash
# Check why pod is pending
kubectl describe pod <pod-name>

# Look for events like:
# - "No nodes are available"
# - "Insufficient cpu/memory"
# - "persistentvolumeclaim not found"
# - "node(s) didn't match Pod's node affinity"
```

### Common Causes and Solutions

| Cause | Events/Signs | Solution |
|-------|--------------|----------|
| **Insufficient resources** | `Insufficient cpu` or `Insufficient memory` | Reduce resource requests or add nodes |
| **No matching nodes** | `0/3 nodes are available` | Check node selectors, taints, affinity |
| **PVC not bound** | `persistentvolumeclaim "x" not found` | Create PV or StorageClass |
| **Unschedulable node** | All nodes have NoSchedule taint | Add toleration or untaint node |
| **ImagePullBackOff** | Stuck pulling image | See ImagePullBackOff section |

### Debugging Commands

```bash
# Check node resources
kubectl describe nodes | grep -A 5 "Allocated resources"
kubectl top nodes

# Check node taints
kubectl describe nodes | grep Taints

# Check if PVC exists and is bound
kubectl get pvc -n <namespace>

# Check scheduling requirements in pod spec
kubectl get pod <pod> -o yaml | grep -A 10 "nodeSelector\|affinity\|tolerations"
```

## CrashLoopBackOff

### Symptoms

```bash
kubectl get pods
NAME    READY   STATUS             RESTARTS   AGE
nginx   0/1     CrashLoopBackOff   5          10m
```

### What's Happening

```
Container starts → Crashes → Kubernetes restarts it → Crashes again
     ↓
Backoff timer increases: 10s → 20s → 40s → ... → 5min max
```

### Diagnosis

```bash
# Check what's causing the crash
kubectl describe pod <pod-name>

# Check logs (CRITICAL)
kubectl logs <pod-name>

# Check previous container logs (if restarted)
kubectl logs <pod-name> --previous

# Check exit code
kubectl get pod <pod-name> -o jsonpath='{.status.containerStatuses[0].lastState.terminated.exitCode}'
```

### Common Causes and Solutions

| Exit Code | Meaning | Likely Cause |
|-----------|---------|--------------|
| 0 | Success | Container completed (shouldn't restart) |
| 1 | General error | Application error - check logs |
| 126 | Permission denied | Command not executable |
| 127 | Command not found | Wrong entrypoint/command |
| 137 | SIGKILL (128+9) | OOMKilled or manual kill |
| 139 | SIGSEGV (128+11) | Segmentation fault |
| 143 | SIGTERM (128+15) | Graceful termination |

### Resolution Steps

```bash
# 1. Check logs for application errors
kubectl logs <pod-name> --previous

# 2. Check if liveness probe is killing container
kubectl describe pod <pod-name> | grep -A 5 Liveness

# 3. Check resource limits (OOMKilled)
kubectl describe pod <pod-name> | grep -A 2 "Last State:"

# 4. Verify command/args are correct
kubectl get pod <pod-name> -o yaml | grep -A 5 "command:\|args:"

# 5. Check environment variables
kubectl exec <pod-name> -- env  # if pod runs briefly

# 6. Test locally
docker run <image> <command>
```

### Liveness Probe Killing Container

```yaml
# Common issue: probe too aggressive
livenessProbe:
  httpGet:
    path: /health
    port: 8080
  initialDelaySeconds: 5    # Too short for slow-starting apps
  periodSeconds: 5
  failureThreshold: 3

# Fix: increase initial delay
livenessProbe:
  httpGet:
    path: /health
    port: 8080
  initialDelaySeconds: 30   # Give app time to start
  periodSeconds: 10
  failureThreshold: 3
```

## ImagePullBackOff

### Symptoms

```bash
kubectl get pods
NAME    READY   STATUS             RESTARTS   AGE
nginx   0/1     ImagePullBackOff   0          5m

# Or initially:
NAME    READY   STATUS         RESTARTS   AGE
nginx   0/1     ErrImagePull   0          1m
```

### Diagnosis

```bash
# Check the error message
kubectl describe pod <pod-name>

# Look for:
# - "repository does not exist"
# - "unauthorized: authentication required"
# - "manifest unknown"
# - "connection refused"
```

### Common Causes and Solutions

| Error Message | Cause | Solution |
|---------------|-------|----------|
| `repository does not exist` | Wrong image name | Verify image name and registry |
| `manifest unknown` | Tag doesn't exist | Check available tags |
| `unauthorized` | Private registry, no credentials | Add imagePullSecret |
| `connection refused` | Network/firewall issue | Check node network, DNS |
| `x509: certificate` | TLS certificate issue | Configure insecure registry or add CA |

### Resolution Steps

```bash
# 1. Verify image exists
docker pull <image>:<tag>  # Test on local machine

# 2. Check imagePullSecrets
kubectl get pod <pod-name> -o jsonpath='{.spec.imagePullSecrets}'

# 3. Verify secret exists and has correct data
kubectl get secret <secret-name> -o yaml
kubectl get secret <secret-name> -o jsonpath='{.data.\.dockerconfigjson}' | base64 -d

# 4. Create imagePullSecret if missing
kubectl create secret docker-registry regcred \
  --docker-server=<registry> \
  --docker-username=<user> \
  --docker-password=<password>

# 5. Add to pod spec
spec:
  imagePullSecrets:
  - name: regcred
```

## CreateContainerConfigError

### Symptoms

```bash
kubectl get pods
NAME    READY   STATUS                       RESTARTS   AGE
nginx   0/1     CreateContainerConfigError   0          5m
```

### Common Causes

```bash
# 1. Missing ConfigMap
Error: configmap "app-config" not found

# 2. Missing Secret
Error: secret "app-secret" not found

# 3. Missing ServiceAccount
Error: serviceaccount "custom-sa" not found

# 4. Wrong key in ConfigMap/Secret
Error: key "config.yaml" not found in configmap "app-config"
```

### Diagnosis

```bash
# Check events
kubectl describe pod <pod-name>

# Verify ConfigMap exists
kubectl get configmap <cm-name> -n <namespace>

# Verify Secret exists
kubectl get secret <secret-name> -n <namespace>

# Verify ServiceAccount exists
kubectl get serviceaccount <sa-name> -n <namespace>

# Check what the pod is looking for
kubectl get pod <pod-name> -o yaml | grep -A 10 "configMapRef\|secretRef\|serviceAccountName"
```

### Resolution

```bash
# Create missing ConfigMap
kubectl create configmap app-config --from-file=config.yaml

# Create missing Secret
kubectl create secret generic app-secret --from-literal=password=secret123

# Create missing ServiceAccount
kubectl create serviceaccount custom-sa

# Or fix the pod spec to reference correct names
```

## OOMKilled

### Symptoms

```bash
kubectl describe pod <pod-name>
# Shows:
#   Last State:     Terminated
#     Reason:       OOMKilled
#     Exit Code:    137
```

### Diagnosis

```bash
# Check memory limit vs usage
kubectl describe pod <pod-name> | grep -A 3 "Limits:"
kubectl top pod <pod-name>

# Check if memory limit is set
kubectl get pod <pod-name> -o yaml | grep -A 5 "resources:"
```

### Common Causes

| Cause | Signs | Solution |
|-------|-------|----------|
| Limit too low | App needs more memory | Increase memory limit |
| Memory leak | Usage grows over time | Fix application code |
| No limit set | Node runs out of memory | Set appropriate limits |
| JVM heap too large | Java app exceeds container limit | Align JVM heap with container limit |

### Resolution

```yaml
# Increase memory limit
resources:
  requests:
    memory: "256Mi"
  limits:
    memory: "512Mi"  # Increase if app legitimately needs more

# For Java apps, ensure heap fits within limit
# Container limit: 512Mi
# JVM: -Xmx400m (leave room for non-heap memory)
```

## Interview Questions

**Q: A pod is stuck in Pending state. What do you check?**
> 1. `kubectl describe pod` to see events. 2. Check for "Insufficient cpu/memory" - need more resources or smaller requests. 3. Check for node selector/affinity mismatches. 4. Check for unbound PVCs. 5. Check for taints without tolerations.

**Q: How do you troubleshoot CrashLoopBackOff?**
> 1. `kubectl logs <pod> --previous` to see why it crashed. 2. Check exit code to understand failure type (137=OOMKilled, 1=app error). 3. Check if liveness probe is killing the container. 4. Verify command/args are correct. 5. Check for missing environment variables or configs.

**Q: What causes ImagePullBackOff?**
> Wrong image name/tag, private registry without imagePullSecrets, network issues preventing access to registry, or registry being down. Check `kubectl describe pod` for specific error message.

**Q: What does exit code 137 mean?**
> Exit code 137 = 128 + 9 (SIGKILL). Usually indicates OOMKilled - the container exceeded its memory limit and was killed by the kernel. Solution: increase memory limit or fix memory leak.

**Q: How do you fix CreateContainerConfigError?**
> Check `kubectl describe pod` for the specific missing resource (ConfigMap, Secret, or ServiceAccount). Create the missing resource or fix the reference in the pod spec.

**Q: A pod keeps getting OOMKilled. How do you fix it?**
> 1. Check current memory limit and actual usage with `kubectl top pod`. 2. Either increase the memory limit if the app legitimately needs more, or investigate for memory leaks. 3. For Java apps, ensure JVM heap settings align with container limits.

## Quick Reference

```bash
# Pending
kubectl describe pod <pod>              # Check events for reason
kubectl describe nodes | grep -A 5 Allocated
kubectl get pvc                         # Check volume claims

# CrashLoopBackOff
kubectl logs <pod> --previous           # See crash reason
kubectl describe pod <pod>              # Check exit code, probe failures

# ImagePullBackOff
kubectl describe pod <pod>              # See pull error
kubectl get pod <pod> -o yaml | grep imagePullSecrets

# CreateContainerConfigError
kubectl describe pod <pod>              # See what's missing
kubectl get configmap,secret -n <ns>    # Verify resources exist

# OOMKilled
kubectl describe pod <pod> | grep -A 3 "Last State:"
kubectl top pod <pod>                   # Check memory usage
```

Test using registry‑specific APIs (optional but useful)
Harbor
bash
curl -u "user:password" https://harbor.example.com/api/v2.0/projects
GitLab Container Registry
bash
curl -u "user:password" https://gitlab.example.com/jwt/auth
GitHub Container Registry
bash
curl -u "user:token" https://ghcr.io/v2/
AWS ECR
ECR uses tokens, so you test by requesting a token:

bash
aws ecr get-login-password --region <region>


Test the credentials using Artifactory’s REST API
Artifactory exposes a simple endpoint that requires authentication:

Option A — Ping the system endpoint
bash
curl -u "user:password" https://my-artifactory.example.com/artifactory/api/system/ping
Expected results:

Valid credentials → OK

Invalid credentials → 401 Unauthorized

This is the most reliable test.

Option B — Test access to a repository
If you want to confirm access to a specific Docker repo:

bash
curl -u "user:password" https://my-artifactory.example.com/artifactory/api/docker/<repo-name>/v2/
Valid credentials + correct permissions:

Returns 200 OK or a token challenge (normal for Docker v2)

Invalid credentials or insufficient permissions:

401 Unauthorized

403 Forbidden

🧱 Step 3 — Test pulling via container runtime (optional)
If you're on a Kubernetes node and want to test exactly what the node sees:

bash
sudo crictl pull <registry>/<image>:<tag> --creds user:password
This bypasses Kubernetes and talks directly to containerd/CRI‑O.

🌐 Step 4 — Test network reachability (if needed)
bash
curl -v https://my-artifactory.example.com/artifactory/
If this fails, the issue is network or TLS, not credentials.

🧩 Summary
To test Artifactory credentials without Docker, use:

bash
curl -u "user:password" https://<artifactory>/artifactory/api/system/ping