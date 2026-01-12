# Solution: Lab 02 - CrashLoopBackOff (OOMKilled)

## Root Cause

The container's memory limit (10Mi) is too low for the application's memory requirements. When the application tries to allocate more memory than the limit allows, the Linux kernel's OOM Killer terminates the process.

## Diagnosis Steps

### 1. Check pod status

```bash
kubectl get pods -n lab-02
```

Output shows pods in `CrashLoopBackOff` with increasing restart count:
```
NAME                          READY   STATUS             RESTARTS   AGE
memory-app-xxxxx-yyyyy        0/1     CrashLoopBackOff   3          2m
```

### 2. Describe the pod (key step!)

```bash
kubectl describe pod -l app=memory-app -n lab-02
```

Look for the **Last State** section:
```
Last State:     Terminated
  Reason:       OOMKilled
  Exit Code:    137
```

This tells us:
- **OOMKilled**: Container was killed because it ran out of memory
- **Exit Code 137**: 128 + 9 = SIGKILL (killed by kernel)

### 3. Check the container's resource limits

```bash
kubectl get deployment memory-app -n lab-02 -o yaml | grep -A 10 resources
```

Shows:
```yaml
resources:
  limits:
    memory: 10Mi
```

10Mi is very low - most applications need more than this.

### 4. Check container logs (may be empty for OOM)

```bash
kubectl logs -l app=memory-app -n lab-02 --previous
```

For OOMKilled, logs might not show anything useful because the kernel kills the process abruptly.

## Fix

Increase the memory limit to give the application enough memory:

### Option 1: Using kubectl set resources

```bash
kubectl set resources deployment/memory-app -n lab-02 --limits=memory=128Mi
```

### Option 2: Edit the deployment

```bash
kubectl edit deployment memory-app -n lab-02
```

Change:
```yaml
resources:
  limits:
    memory: 10Mi    # Change to 128Mi or higher
```

### Option 3: Patch the deployment

```bash
kubectl patch deployment memory-app -n lab-02 --type='json' -p='[
  {"op": "replace", "path": "/spec/template/spec/containers/0/resources/limits/memory", "value": "128Mi"}
]'
```

## Why This Happened

Common causes of OOMKilled:
- Memory limits set too low during initial deployment
- Application memory usage grew over time (data, caching, leaks)
- Memory limits copied from a different environment
- Developer testing worked because local Docker has no limits by default

## Key Interview Points

1. **Exit code 137** = 128 + 9 = SIGKILL = OOM Killed
2. **OOMKilled** appears in `kubectl describe pod` under Last State
3. Container logs may be empty or truncated for OOMKilled (process killed abruptly)
4. Memory **limits** are enforced by the kernel; exceeding them = death
5. Memory **requests** affect scheduling but don't kill containers
6. In production, set requests = limits for predictable behavior

## Exit Code Reference

| Exit Code | Meaning |
|-----------|---------|
| 0 | Success (container exited normally) |
| 1 | Application error |
| 137 | SIGKILL (128+9) - Usually OOMKilled |
| 139 | SIGSEGV (128+11) - Segmentation fault |
| 143 | SIGTERM (128+15) - Graceful termination |

## Verification

```bash
./verify.sh
```

Expected: Lab 02 PASSED!
