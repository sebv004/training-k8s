# Security Contexts

## Core Concepts

### What is a Security Context?

Security contexts define privilege and access control settings for pods and containers. They control:
- User/group IDs the process runs as
- Linux capabilities
- Privilege escalation
- Filesystem permissions
- SELinux/AppArmor/Seccomp profiles

### Pod vs Container Security Context

| Level | Scope | Field |
|-------|-------|-------|
| **Pod** | All containers in pod | `spec.securityContext` |
| **Container** | Single container | `spec.containers[].securityContext` |

**Precedence:** Container settings override pod settings.

### Common Settings

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: secure-pod
spec:
  securityContext:              # Pod-level
    runAsUser: 1000             # User ID for all containers
    runAsGroup: 3000            # Primary group ID
    fsGroup: 2000               # Group ID for volume ownership
    runAsNonRoot: true          # Must run as non-root

  containers:
  - name: app
    image: nginx
    securityContext:            # Container-level (overrides pod)
      runAsUser: 2000           # Different user for this container
      allowPrivilegeEscalation: false
      readOnlyRootFilesystem: true
      capabilities:
        drop: ["ALL"]
        add: ["NET_BIND_SERVICE"]
```

### runAsUser / runAsGroup

```yaml
securityContext:
  runAsUser: 1000      # Process UID
  runAsGroup: 3000     # Process primary GID
```

- **runAsUser:** UID the container process runs as
- **runAsGroup:** Primary GID for the process
- Overrides user specified in container image

### runAsNonRoot

```yaml
securityContext:
  runAsNonRoot: true   # Container must not run as UID 0
```

- Kubernetes validates at pod creation
- If image runs as root by default, pod fails to start
- Use with `runAsUser` to specify a non-root UID

### fsGroup

```yaml
securityContext:
  fsGroup: 2000        # Group ownership for mounted volumes
```

- Sets group ownership on mounted volumes
- All files in volumes will be owned by this GID
- Processes can write to volumes using this group
- **Only applies to volume types that support ownership** (emptyDir, PVCs)

### fsGroupChangePolicy

```yaml
securityContext:
  fsGroup: 2000
  fsGroupChangePolicy: "OnRootMismatch"  # or "Always"
```

- **Always:** Change ownership on every mount (default)
- **OnRootMismatch:** Only change if root doesn't match fsGroup

### readOnlyRootFilesystem

```yaml
securityContext:
  readOnlyRootFilesystem: true
```

- Makes the container's root filesystem read-only
- Prevents writing to container filesystem
- Use `emptyDir` volumes for writable directories (logs, tmp)

### allowPrivilegeEscalation

```yaml
securityContext:
  allowPrivilegeEscalation: false
```

- Controls whether a process can gain more privileges than parent
- `false` prevents setuid binaries, sudo, etc.
- Recommended: always set to `false` unless required

### privileged Mode

```yaml
securityContext:
  privileged: true     # DANGEROUS - full host access
```

- Container gets all host capabilities
- Access to all devices
- Can modify host kernel parameters
- **Avoid unless absolutely necessary** (e.g., CNI plugins)

### Linux Capabilities

```yaml
securityContext:
  capabilities:
    drop: ["ALL"]                    # Remove all capabilities
    add: ["NET_BIND_SERVICE"]        # Add only what's needed
```

**Common capabilities:**
| Capability | Purpose |
|------------|---------|
| `NET_BIND_SERVICE` | Bind to ports < 1024 |
| `NET_ADMIN` | Network configuration |
| `SYS_TIME` | Modify system clock |
| `SYS_PTRACE` | Debug/trace processes |
| `CHOWN` | Change file ownership |
| `SETUID`/`SETGID` | Change UID/GID |

**Best practice:** Drop ALL, add only what's needed.

### SELinux Options

```yaml
securityContext:
  seLinuxOptions:
    level: "s0:c123,c456"
    role: "object_r"
    type: "svirt_sandbox_file_t"
    user: "system_u"
```

### Seccomp Profile

```yaml
securityContext:
  seccompProfile:
    type: RuntimeDefault    # or Localhost, Unconfined
    # localhostProfile: profiles/my-profile.json  # For Localhost type
```

**Types:**
- `RuntimeDefault` - Container runtime's default profile
- `Localhost` - Custom profile from node
- `Unconfined` - No seccomp filtering

## Pod vs Container: What Goes Where?

| Setting | Pod Level | Container Level |
|---------|:---------:|:---------------:|
| runAsUser | ✓ | ✓ (overrides) |
| runAsGroup | ✓ | ✓ (overrides) |
| runAsNonRoot | ✓ | ✓ (overrides) |
| fsGroup | ✓ | ✗ |
| fsGroupChangePolicy | ✓ | ✗ |
| supplementalGroups | ✓ | ✗ |
| readOnlyRootFilesystem | ✗ | ✓ |
| allowPrivilegeEscalation | ✗ | ✓ |
| privileged | ✗ | ✓ |
| capabilities | ✗ | ✓ |
| seccompProfile | ✓ | ✓ (overrides) |
| seLinuxOptions | ✓ | ✓ (overrides) |

## Essential Commands

```bash
# Check what user a container is running as
kubectl exec my-pod -- id

# Check filesystem permissions in pod
kubectl exec my-pod -- ls -la /data

# Check capabilities
kubectl exec my-pod -- cat /proc/1/status | grep Cap

# Verify readOnlyRootFilesystem
kubectl exec my-pod -- touch /test  # Should fail

# View pod security context
kubectl get pod my-pod -o jsonpath='{.spec.securityContext}'

# View container security context
kubectl get pod my-pod -o jsonpath='{.spec.containers[0].securityContext}'
```

## Interview Questions

**Q: What's the difference between pod and container security context?**
> Pod security context applies to all containers and defines volume ownership (fsGroup). Container security context applies to individual containers and can override pod settings. Some settings like capabilities and privileged only exist at container level.

**Q: What does fsGroup do?**
> fsGroup sets the group ownership of files in mounted volumes. All files in supported volume types will be owned by this GID, and processes in the pod can access them as this supplementary group.

**Q: How do you prevent a container from running as root?**
> Set `runAsNonRoot: true` in the security context. Kubernetes will reject pods where the container would run as UID 0. Combine with `runAsUser` to specify a non-root UID.

**Q: What are Linux capabilities?**
> Capabilities split root privileges into distinct units. Instead of full root access, you grant specific capabilities like `NET_BIND_SERVICE` (bind low ports) or `NET_ADMIN` (network config). Best practice is to drop ALL and add only what's needed.

**Q: When would you use privileged mode?**
> Only for containers that need full host access, like CNI plugins, storage drivers, or some monitoring agents. Privileged mode gives all capabilities and device access—avoid unless absolutely required.

**Q: What does readOnlyRootFilesystem do?**
> It makes the container's root filesystem read-only, preventing any writes. Applications needing writable directories use emptyDir volumes for those paths.

**Q: What's allowPrivilegeEscalation?**
> When false, prevents a process from gaining more privileges than its parent (blocks setuid binaries, sudo). Should be false unless the container specifically needs privilege escalation.

## Common Mistakes

| Mistake | Correction |
|---------|------------|
| fsGroup at container level | fsGroup only works at pod level |
| Expecting fsGroup on all volumes | Only works with volumes that support ownership (not hostPath) |
| readOnlyRootFilesystem without volumes | App needs writable dirs; add emptyDir for /tmp, logs, etc. |
| privileged: true for convenience | Only use when truly needed; prefer capabilities |
| Forgetting runAsNonRoot enforcement | Container may have root as default; set both runAsNonRoot and runAsUser |
| Adding capabilities without dropping | Always drop: ["ALL"] first, then add specific ones |

## Common Patterns

### Hardened Container
```yaml
apiVersion: v1
kind: Pod
metadata:
  name: hardened-pod
spec:
  securityContext:
    runAsNonRoot: true
    runAsUser: 10000
    runAsGroup: 10000
    fsGroup: 10000
  containers:
  - name: app
    image: my-app:latest
    securityContext:
      allowPrivilegeEscalation: false
      readOnlyRootFilesystem: true
      capabilities:
        drop: ["ALL"]
    volumeMounts:
    - name: tmp
      mountPath: /tmp
    - name: cache
      mountPath: /var/cache
  volumes:
  - name: tmp
    emptyDir: {}
  - name: cache
    emptyDir: {}
```

### Web Server Binding to Port 80
```yaml
apiVersion: v1
kind: Pod
metadata:
  name: web-server
spec:
  securityContext:
    runAsUser: 1000
    runAsGroup: 1000
  containers:
  - name: nginx
    image: nginx
    securityContext:
      capabilities:
        drop: ["ALL"]
        add: ["NET_BIND_SERVICE"]  # Allow binding to port 80
```

### Shared Volume Access
```yaml
apiVersion: v1
kind: Pod
metadata:
  name: shared-data
spec:
  securityContext:
    fsGroup: 2000             # Both containers access volume via this group
  containers:
  - name: writer
    image: busybox
    command: ["sh", "-c", "echo data > /data/file && sleep 3600"]
    securityContext:
      runAsUser: 1000
    volumeMounts:
    - name: shared
      mountPath: /data
  - name: reader
    image: busybox
    command: ["sh", "-c", "cat /data/file && sleep 3600"]
    securityContext:
      runAsUser: 2000         # Different user, same fsGroup
    volumeMounts:
    - name: shared
      mountPath: /data
  volumes:
  - name: shared
    emptyDir: {}
```

## Quick Reference

| Goal | Setting |
|------|---------|
| Run as non-root | `runAsNonRoot: true`, `runAsUser: 1000` |
| Read-only filesystem | `readOnlyRootFilesystem: true` + emptyDir volumes |
| Minimal capabilities | `capabilities: {drop: ["ALL"]}` |
| No privilege escalation | `allowPrivilegeEscalation: false` |
| Volume group access | `fsGroup: 2000` (pod level) |
