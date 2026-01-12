# Solution: Lab 10 - Volume Mount Failure (Wrong subPath)

## Root Cause

The volumeMount uses `subPath: configuration.yaml` but the ConfigMap key is `config.yaml`. When using `subPath` with ConfigMaps, the subPath value must exactly match a key in the ConfigMap. Since there's no key named `configuration.yaml`, an empty file is mounted.

## Diagnosis Steps

### 1. Check pod status

```bash
kubectl get pods -n lab-10
```

Output shows pods in `CrashLoopBackOff`:
```
NAME                   READY   STATUS             RESTARTS   AGE
app-xxxxx-yyyyy        0/1     CrashLoopBackOff   3          2m
```

### 2. Check the logs

```bash
kubectl logs -l app=myapp -n lab-10
```

Output shows:
```
Error: config.yaml: no such file or directory
Expected config at: /etc/app/config.yaml
```

The app can't find the config file.

### 3. Check the ConfigMap

```bash
kubectl get configmap app-config -n lab-10 -o yaml
```

Output shows the ConfigMap has data:
```yaml
data:
  config.yaml: |
    server:
      port: 8080
    ...
```

Note: The key is `config.yaml`.

### 4. Check the deployment's volume configuration (key step!)

```bash
kubectl get deployment app -n lab-10 -o yaml | grep -A 20 "volumeMounts:"
```

Look at the volumeMount:
```yaml
volumeMounts:
- mountPath: /etc/app/config.yaml
  name: config
  subPath: configuration.yaml  # <-- PROBLEM!
```

And the volume:
```yaml
volumes:
- configMap:
    name: app-config
  name: config
```

### 5. Compare subPath with ConfigMap keys

The subPath is `configuration.yaml` but the ConfigMap key is `config.yaml`.

**This is the bug!** When subPath doesn't match any ConfigMap key:
- An empty file is created at the mount point
- The app fails because the config is empty/missing

## Fix

Change the subPath to match the ConfigMap key.

### Option 1: Patch the deployment

```bash
kubectl patch deployment app -n lab-10 --type='json' -p='[
  {
    "op": "replace",
    "path": "/spec/template/spec/containers/0/volumeMounts/0/subPath",
    "value": "config.yaml"
  }
]'
```

### Option 2: Edit the deployment directly

```bash
kubectl edit deployment app -n lab-10
```

Change:
```yaml
subPath: configuration.yaml
```

To:
```yaml
subPath: config.yaml
```

### Option 3: Don't use subPath (mount entire ConfigMap)

If you don't need to mount a single file, you can mount the entire ConfigMap:

```bash
kubectl patch deployment app -n lab-10 --type='json' -p='[
  {
    "op": "replace",
    "path": "/spec/template/spec/containers/0/volumeMounts/0/mountPath",
    "value": "/etc/app"
  },
  {
    "op": "remove",
    "path": "/spec/template/spec/containers/0/volumeMounts/0/subPath"
  }
]'
```

This mounts the ConfigMap as a directory where each key becomes a file.

## Understanding subPath

| Scenario | subPath | Result |
|----------|---------|--------|
| subPath matches key | `subPath: config.yaml` (key exists) | File mounted with content |
| subPath doesn't match | `subPath: wrong.yaml` (no such key) | Empty file mounted |
| No subPath | (field omitted) | Entire ConfigMap as directory |

### When to use subPath

- **Use subPath** when you want to mount a single ConfigMap key as a file without replacing the entire directory
- **Don't use subPath** when you want to mount all ConfigMap keys as files in a directory

### subPath pitfalls

1. **Must exactly match key name** (case-sensitive)
2. **Typos cause silent failures** (empty file instead of error)
3. **Changes to ConfigMap won't propagate** to subPath mounts (unlike regular mounts)

## Why This Happened

Common causes:
- Typo in subPath field
- ConfigMap key was renamed but volumeMount wasn't updated
- Copy-paste error from another config
- Confusion between "config.yaml" and "configuration.yaml"

## Key Interview Points

1. **subPath must exactly match ConfigMap key** - typos cause empty files
2. **kubectl describe pod** shows volume mount configuration
3. **Empty file ≠ missing file** - subPath creates empty file if key doesn't exist
4. **kubectl exec** to verify what's actually in the container
5. Changes to ConfigMap data won't propagate to subPath mounts (need pod restart)

## Verification

```bash
./verify.sh
```

Expected: Lab 10 PASSED!
