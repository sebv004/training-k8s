# Solution: Lab 01 - CrashLoopBackOff (Configuration Error)

## Root Cause

The application requires a `DATABASE_URL` environment variable to start, but the deployment was created without it. The container exits immediately with an error because the required configuration is missing.

## Diagnosis Steps

### 1. Check pod status

```bash
kubectl get pods -n lab-01
```

Output shows pods in `CrashLoopBackOff` state with multiple restarts:
```
NAME                      READY   STATUS             RESTARTS   AGE
webapp-xxxxx-yyyyy        0/1     CrashLoopBackOff   3          2m
```

### 2. Describe the pod for more details

```bash
kubectl describe pod -l app=webapp -n lab-01
```

Look at:
- **State**: Shows `Waiting` with reason `CrashLoopBackOff`
- **Last State**: Shows `Terminated` with exit code (non-zero means error)
- **Events**: May show container starting and stopping

### 3. Check container logs (key step!)

```bash
kubectl logs -l app=webapp -n lab-01 --previous
```

This shows logs from the **previous crashed container**. Output reveals:
```
Error: DATABASE_URL environment variable is required
```

This is the smoking gun - the application tells us exactly what's wrong.

### 4. Verify the deployment spec

```bash
kubectl get deployment webapp -n lab-01 -o yaml | grep -A 20 "containers:"
```

Notice there's no `env:` section - no environment variables are configured.

## Fix

Add the required environment variable to the deployment:

### Option 1: Using kubectl set env (quickest)

```bash
kubectl set env deployment/webapp DATABASE_URL="postgres://db:5432/app" -n lab-01
```

### Option 2: Edit the deployment directly

```bash
kubectl edit deployment webapp -n lab-01
```

Add under `spec.template.spec.containers[0]`:
```yaml
env:
- name: DATABASE_URL
  value: "postgres://db:5432/app"
```

### Option 3: Patch the deployment

```bash
kubectl patch deployment webapp -n lab-01 --type='json' -p='[
  {
    "op": "add",
    "path": "/spec/template/spec/containers/0/env",
    "value": [{"name": "DATABASE_URL", "value": "postgres://db:5432/app"}]
  }
]'
```

## Why This Happened

Common causes of missing environment variables:
- Deployment copied from another environment without updating config
- ConfigMap or Secret not created before deployment
- Typo in env var name (case-sensitive!)
- Environment variable referenced from ConfigMap/Secret that doesn't exist

## Key Interview Points

1. **CrashLoopBackOff** means the container is crashing repeatedly
2. **`kubectl logs --previous`** is essential for seeing what a crashed container logged
3. Exit codes matter: non-zero = error, 137 = OOM killed, 1 = application error
4. Always check if required configuration (env vars, ConfigMaps, Secrets) exists

## Verification

```bash
./verify.sh
```

Expected: Lab 01 PASSED!
