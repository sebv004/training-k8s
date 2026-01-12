# Debugging Pods

## Core Concepts

### The Debugging Toolkit

| Tool | Purpose |
|------|---------|
| `kubectl describe` | Full pod details including events |
| `kubectl logs` | Container stdout/stderr |
| `kubectl exec` | Run commands inside container |
| `kubectl debug` | Ephemeral debug containers |
| `kubectl get events` | Cluster-wide event history |

### Debugging Flow

```
Pod Issue Detected
       ↓
kubectl describe pod → Check events, conditions, status
       ↓
kubectl logs → Check application output
       ↓
kubectl exec → Interactive debugging if needed
       ↓
kubectl debug → When container lacks tools
```

## kubectl describe

The first command for any pod issue. Shows complete pod state including events.

```bash
# Describe a pod
kubectl describe pod <pod-name> -n <namespace>

# Key sections to examine:
# - Status: Current pod phase
# - Conditions: Ready, ContainersReady, Initialized, PodScheduled
# - Events: Recent actions and errors (most useful)
# - Containers: State, restart count, last state
```

### What to Look For in describe Output

```yaml
# Status section
Status:       Running          # Or Pending, Failed, etc.

# Conditions section - all should be True when healthy
Conditions:
  Type              Status
  Initialized       True       # Init containers completed
  Ready             True       # Pod can serve traffic
  ContainersReady   True       # All containers running
  PodScheduled      True       # Pod assigned to node

# Container state
State:          Running
  Started:      Mon, 01 Jan 2024 10:00:00 +0000
Last State:     Terminated
  Reason:       Error          # Why it crashed before
  Exit Code:    1

# Events section (scroll to bottom)
Events:
  Type     Reason     Age   Message
  ----     ------     ----  -------
  Warning  Failed     1m    Error: ImagePullBackOff
  Normal   Pulling    2m    Pulling image "nginx:latest"
```

## kubectl logs

### Basic Log Commands

```bash
# Current container logs
kubectl logs <pod-name>

# Logs from specific namespace
kubectl logs <pod-name> -n <namespace>

# Logs from specific container in multi-container pod
kubectl logs <pod-name> -c <container-name>

# Previous container logs (after restart)
kubectl logs <pod-name> --previous

# Follow logs in real-time
kubectl logs <pod-name> -f

# Last N lines
kubectl logs <pod-name> --tail=100

# Logs since time
kubectl logs <pod-name> --since=1h
kubectl logs <pod-name> --since=30m

# All containers in pod
kubectl logs <pod-name> --all-containers=true

# Logs from all pods with label
kubectl logs -l app=nginx --all-containers=true
```

### Log Troubleshooting

```bash
# No logs? Container might not have started
kubectl describe pod <pod-name>  # Check events

# Logs say "permission denied"? Check ServiceAccount
kubectl get pod <pod-name> -o jsonpath='{.spec.serviceAccountName}'

# Application not logging? Check if it logs to file instead of stdout
kubectl exec <pod-name> -- cat /var/log/app.log
```

## kubectl exec

### Basic exec Commands

```bash
# Run single command
kubectl exec <pod-name> -- <command>

# Examples
kubectl exec nginx -- ls /etc/nginx
kubectl exec nginx -- cat /etc/nginx/nginx.conf
kubectl exec nginx -- whoami

# Interactive shell
kubectl exec -it <pod-name> -- /bin/bash
kubectl exec -it <pod-name> -- /bin/sh    # If bash not available

# Specific container in multi-container pod
kubectl exec -it <pod-name> -c <container> -- /bin/sh

# With namespace
kubectl exec -it <pod-name> -n <namespace> -- /bin/sh
```

### Common Debugging Commands Inside Pod

```bash
# Network debugging
curl -v http://service-name:port
wget -qO- http://service-name:port
nslookup service-name
cat /etc/resolv.conf

# Process debugging
ps aux
top

# Filesystem
df -h
ls -la /app
cat /app/config.yaml

# Environment
env | grep -i <pattern>
printenv

# Connectivity
ping <ip>
nc -zv <host> <port>
```

## Ephemeral Debug Containers

### When to Use

- Container image has no shell (distroless, scratch)
- Container lacks debugging tools (curl, nslookup)
- Don't want to modify running container
- Need root access for debugging

### kubectl debug Command

```bash
# Add debug container to running pod
kubectl debug -it <pod-name> --image=busybox --target=<container>

# With specific image containing more tools
kubectl debug -it <pod-name> --image=nicolaka/netshoot --target=<container>

# Debug with shell
kubectl debug -it <pod-name> --image=busybox -- /bin/sh

# Copy pod and debug (doesn't affect original)
kubectl debug <pod-name> -it --copy-to=debug-pod --container=debug --image=busybox

# Debug node (creates privileged pod on node)
kubectl debug node/<node-name> -it --image=busybox
```

### Debug Container Images

| Image | Tools Available |
|-------|-----------------|
| `busybox` | Basic shell, wget, nslookup |
| `nicolaka/netshoot` | curl, tcpdump, netstat, dig, nmap |
| `alpine` | Package manager (apk), shell |
| `ubuntu` | Full Linux environment |

### Example: Debug Distroless Container

```bash
# Original pod has no shell
kubectl exec nginx-distroless -- /bin/sh
# Error: /bin/sh not found

# Use ephemeral debug container
kubectl debug -it nginx-distroless --image=busybox --target=nginx

# Now you can see process filesystem
ls /proc/1/root/
cat /proc/1/root/etc/nginx/nginx.conf
```

## Events

### Viewing Events

```bash
# Events in namespace (sorted by time)
kubectl get events -n <namespace> --sort-by='.lastTimestamp'

# Warning events only
kubectl get events --field-selector type=Warning

# Events for specific pod
kubectl get events --field-selector involvedObject.name=<pod-name>

# Events for specific node
kubectl get events --field-selector involvedObject.name=<node-name>

# Watch events in real-time
kubectl get events -w

# All events cluster-wide
kubectl get events -A --sort-by='.lastTimestamp'
```

### Common Event Messages

| Event | Meaning |
|-------|---------|
| `Scheduled` | Pod assigned to node |
| `Pulling` | Downloading container image |
| `Pulled` | Image download complete |
| `Created` | Container created |
| `Started` | Container started |
| `Killing` | Container being terminated |
| `BackOff` | Restart backoff (too many failures) |
| `FailedScheduling` | Cannot find suitable node |
| `FailedMount` | Volume mount failed |
| `Unhealthy` | Probe failed |

## Multi-Container Pod Debugging

```bash
# List containers in pod
kubectl get pod <pod-name> -o jsonpath='{.spec.containers[*].name}'

# Logs from specific container
kubectl logs <pod-name> -c <container-name>

# Exec into specific container
kubectl exec -it <pod-name> -c <container-name> -- /bin/sh

# Init container logs
kubectl logs <pod-name> -c <init-container-name>

# All init container names
kubectl get pod <pod-name> -o jsonpath='{.spec.initContainers[*].name}'
```

## Interview Questions

**Q: A pod is running but the application isn't working. How do you debug it?**
> Start with `kubectl describe pod` to check status and events. Then `kubectl logs` to see application output. Use `kubectl exec` to check configuration files, environment variables, and test connectivity. If the container lacks tools, use `kubectl debug` with an ephemeral container.

**Q: How do you view logs from a crashed container?**
> Use `kubectl logs <pod-name> --previous` to see logs from the previous container instance. This is crucial for diagnosing CrashLoopBackOff issues.

**Q: What's the difference between kubectl exec and kubectl debug?**
> `kubectl exec` runs commands in an existing container. `kubectl debug` creates a new ephemeral container (with its own image and tools) that shares the pod's namespaces, useful when the original container lacks debugging tools or has no shell.

**Q: How do you debug a pod that uses a distroless image?**
> Use `kubectl debug -it <pod> --image=busybox --target=<container>` to attach an ephemeral debug container. The debug container shares process namespace and can access the target container's filesystem via `/proc/1/root/`.

**Q: What's the first thing you check when a pod isn't starting?**
> `kubectl describe pod <pod-name>` - scroll to the Events section at the bottom. Events show the timeline of what happened and typically contain error messages explaining why the pod isn't starting.

**Q: How do you get logs from all containers in a pod?**
> Use `kubectl logs <pod-name> --all-containers=true`. For pods selected by label, use `kubectl logs -l app=myapp --all-containers=true`.

## Common Mistakes

| Mistake | Correction |
|---------|------------|
| Not checking events | Always check `kubectl describe` events section first |
| Missing `--previous` flag | Use for logs after container restart |
| Forgetting container name | Specify `-c <container>` in multi-container pods |
| Using bash when unavailable | Try `/bin/sh` or use `kubectl debug` |
| Not sorting events by time | Add `--sort-by='.lastTimestamp'` |
| Looking at wrong namespace | Always specify `-n <namespace>` |

## Quick Reference

```bash
# Standard debugging sequence
kubectl describe pod <pod> -n <ns>           # 1. Status + events
kubectl logs <pod> -n <ns>                    # 2. Current logs
kubectl logs <pod> -n <ns> --previous         # 3. Previous logs
kubectl exec -it <pod> -n <ns> -- /bin/sh    # 4. Interactive shell

# When container has no shell
kubectl debug -it <pod> --image=busybox --target=<container>

# Events
kubectl get events -n <ns> --sort-by='.lastTimestamp'
kubectl get events --field-selector type=Warning
```
