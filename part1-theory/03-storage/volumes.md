# Volumes

Volumes provide storage to containers that survives container restarts (but not necessarily pod deletion). Unlike Docker volumes, Kubernetes volumes have explicit lifetimes tied to their pods.

## Volume Lifecycle

1. Volume is defined in pod spec (`.spec.volumes[]`)
2. Volume is mounted into container(s) (`.spec.containers[].volumeMounts[]`)
3. Volume exists as long as the pod exists
4. When pod is deleted, volume data may or may not persist (depends on type)

## Volume Types

### emptyDir

Temporary storage created when pod is assigned to a node. Deleted when pod is removed.

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: shared-data
spec:
  containers:
  - name: writer
    image: busybox
    command: ["sh", "-c", "echo hello > /data/message; sleep 3600"]
    volumeMounts:
    - name: shared
      mountPath: /data
  - name: reader
    image: busybox
    command: ["sh", "-c", "cat /data/message; sleep 3600"]
    volumeMounts:
    - name: shared
      mountPath: /data
  volumes:
  - name: shared
    emptyDir: {}
```

**Options:**
- `emptyDir: {}` - uses node's default storage
- `emptyDir: { medium: Memory }` - uses tmpfs (RAM-backed, counts against container memory limit)
- `emptyDir: { sizeLimit: 1Gi }` - sets size limit (eviction if exceeded)

**Use cases:**
- Scratch space / temp files
- Sharing data between containers in a pod
- Cache that doesn't need to survive pod restart

### hostPath

Mounts file or directory from host node's filesystem.

```yaml
volumes:
- name: host-data
  hostPath:
    path: /var/log
    type: Directory
```

**Type options:**
| Type | Behavior |
|------|----------|
| `""` (empty) | No checks, creates if doesn't exist |
| `DirectoryOrCreate` | Creates directory if missing |
| `Directory` | Must exist |
| `FileOrCreate` | Creates file if missing |
| `File` | Must exist |
| `Socket` | Unix socket must exist |
| `CharDevice` | Character device must exist |
| `BlockDevice` | Block device must exist |

**Use cases:**
- Running containers that need Docker internals (`/var/run/docker.sock`)
- Node-level logging/monitoring agents (DaemonSets)
- Accessing node certificates or config

**Warnings:**
- Security risk: exposes host filesystem
- Not portable: different nodes may have different contents
- Use with caution in production

### configMap

Injects ConfigMap data as files in a volume.

```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: app-config
data:
  config.json: |
    {"debug": true}
  settings.ini: |
    [main]
    log_level=info
---
apiVersion: v1
kind: Pod
metadata:
  name: app
spec:
  containers:
  - name: app
    image: myapp
    volumeMounts:
    - name: config
      mountPath: /etc/config
  volumes:
  - name: config
    configMap:
      name: app-config
```

**Result:** `/etc/config/config.json` and `/etc/config/settings.ini`

**Options:**
```yaml
volumes:
- name: config
  configMap:
    name: app-config
    items:                    # Mount specific keys only
    - key: config.json
      path: app/config.json   # Custom path within mount
    defaultMode: 0644         # File permissions (octal)
```

**Key behaviors:**
- Files are updated when ConfigMap changes (may take up to 1 minute)
- Mounted as symlinks for atomic updates
- Changes don't trigger pod restart (app must watch for changes)

### secret

Injects Secret data as files. Similar to configMap but for sensitive data.

```yaml
apiVersion: v1
kind: Secret
metadata:
  name: db-creds
type: Opaque
data:
  username: YWRtaW4=      # base64 encoded
  password: cGFzc3dvcmQ=  # base64 encoded
---
apiVersion: v1
kind: Pod
metadata:
  name: app
spec:
  containers:
  - name: app
    image: myapp
    volumeMounts:
    - name: secrets
      mountPath: /etc/secrets
      readOnly: true
  volumes:
  - name: secrets
    secret:
      secretName: db-creds
      defaultMode: 0400    # Restrictive permissions
```

**Options same as configMap:** `items`, `defaultMode`

**Differences from configMap:**
- Stored in tmpfs (not written to disk on node)
- Access can be restricted via RBAC
- Meant for sensitive data (though not encrypted at rest by default)

### projected

Combines multiple volume sources into a single directory.

```yaml
volumes:
- name: all-config
  projected:
    sources:
    - configMap:
        name: app-config
    - secret:
        name: app-secrets
    - downwardAPI:
        items:
        - path: labels
          fieldRef:
            fieldPath: metadata.labels
    - serviceAccountToken:
        path: token
        expirationSeconds: 3600
```

**Use cases:**
- Combining config and secrets in one mount
- Including service account tokens with custom expiration
- Adding pod metadata via downward API

### downwardAPI

Exposes pod/container metadata as files.

```yaml
volumes:
- name: podinfo
  downwardAPI:
    items:
    - path: labels
      fieldRef:
        fieldPath: metadata.labels
    - path: cpu-request
      resourceFieldRef:
        containerName: app
        resource: requests.cpu
```

**Available fields:**
- `metadata.name`, `metadata.namespace`, `metadata.uid`
- `metadata.labels`, `metadata.annotations`
- `spec.nodeName`, `spec.serviceAccountName`
- Resource requests/limits via `resourceFieldRef`

## Volume vs VolumeMount

**Volume** (pod-level): Defines the storage source
```yaml
spec:
  volumes:
  - name: data
    emptyDir: {}
```

**VolumeMount** (container-level): Where to mount it
```yaml
spec:
  containers:
  - volumeMounts:
    - name: data
      mountPath: /app/data
      subPath: app1        # Optional: mount subdirectory only
      readOnly: false      # Default is false
```

## subPath Usage

Mount a subdirectory of the volume instead of the root.

```yaml
volumeMounts:
- name: shared
  mountPath: /app/data
  subPath: app-data    # Mounts <volume>/app-data to /app/data
```

**Use cases:**
- Multiple containers sharing a volume but using different subdirectories
- Mounting a single file from a ConfigMap without replacing the entire directory

**Warning:** `subPath` prevents atomic updates of ConfigMaps/Secrets.

## Interview Questions

**Q: When would you use emptyDir vs PVC?**
- emptyDir: Temporary data, cache, scratch space that can be lost
- PVC: Data that must survive pod rescheduling (databases, uploads)

**Q: What happens to emptyDir data when a pod is deleted?**
- Data is permanently lost. emptyDir lifecycle is tied to pod lifetime.

**Q: How do you share a volume between containers in a pod?**
- Define volume once in `spec.volumes`, mount in each container's `volumeMounts`

**Q: Why is hostPath considered a security risk?**
- Allows container access to host filesystem
- Can be used for privilege escalation if misconfigured
- Makes pods non-portable (node-specific)

**Q: How do you mount only specific keys from a ConfigMap?**
- Use `items` field to specify which keys and their paths

**Q: What's the difference between mounting ConfigMap as volume vs environment variable?**
- Volume: Can be updated without pod restart (auto-refresh)
- Environment: Baked in at pod start, requires restart to change

## Common Mistakes

1. **Forgetting to define volume**: VolumeMount references a volume name that must exist in `spec.volumes`

2. **Wrong mount path**: Mounting to existing directory replaces its contents (use `subPath` for single files)

3. **Using hostPath in production**: Creates node dependency, security risk

4. **Expecting emptyDir to persist**: Data is lost on pod deletion/rescheduling

5. **Ignoring defaultMode**: Default 0644 may be too permissive for secrets

## Quick Reference

```bash
# Check volumes in running pod
kubectl get pod <name> -o jsonpath='{.spec.volumes[*].name}'

# View volume mounts
kubectl describe pod <name> | grep -A5 "Mounts:"

# Create ConfigMap from file
kubectl create configmap app-config --from-file=config.json

# Create Secret from literal
kubectl create secret generic db-creds --from-literal=password=secret123

# Test volume mount
kubectl exec -it <pod> -- ls -la /path/to/mount
```
