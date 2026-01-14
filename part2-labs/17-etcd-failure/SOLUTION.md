# Solution: Lab 17 - etcd Static Pod Failure

## Root Cause

The etcd static pod manifest was modified to use a non-existent data directory (`/var/lib/etcd-broken` instead of `/var/lib/etcd`). Without access to its data directory, etcd cannot start, and without etcd, the API server cannot store or retrieve cluster state.

## Why This Is Critical

etcd is the **cluster database** - it stores all Kubernetes objects (pods, services, deployments, secrets, etc.). The API server depends on etcd for all read/write operations. When etcd is down:

- kubectl commands hang or fail
- No new pods can be scheduled
- No changes can be made to the cluster
- Existing pods continue running (kubelet manages them locally)

## Diagnosis Steps

### 1. Recognize that kubectl fails

```bash
kubectl get nodes
```

Output hangs or shows:
```
The connection to the server localhost:6443 was refused
```

or
```
Unable to connect to the server: dial tcp 127.0.0.1:6443: connect: connection refused
```

### 2. Access the control plane node directly

Since kubectl doesn't work, we need an alternative access path:

```bash
docker exec -it kind-control-plane bash
```

For production clusters, you would SSH to the control plane node.

### 3. Check container status with crictl

Inside the node:

```bash
crictl ps -a
```

Look for the etcd container. You might see it in a crash loop or not running at all:
```
CONTAINER    IMAGE     CREATED        STATE    NAME       ATTEMPT
abc123...    xyz...    5 min ago      Exited   etcd       8
```

### 4. Check etcd container logs

Find the etcd container ID and check its logs:

```bash
crictl ps -a | grep etcd
crictl logs <container-id>
```

The logs will show errors like:
```
failed to verify data dir: open /var/lib/etcd-broken/member/snap/db: no such file or directory
```

or
```
cannot create dir for data /var/lib/etcd-broken: no such file or directory
```

### 5. Inspect the etcd manifest

```bash
cat /etc/kubernetes/manifests/etcd.yaml | grep -E "data-dir|/var/lib"
```

You'll see the incorrect path:
```yaml
    - --data-dir=/var/lib/etcd-broken
    ...
    volumes:
    - hostPath:
        path: /var/lib/etcd-broken
```

### 6. Compare with what actually exists

```bash
ls -la /var/lib/ | grep etcd
```

Output shows:
```
drwx------ 3 root root 4096 ... etcd
```

The actual data is in `/var/lib/etcd`, not `/var/lib/etcd-broken`.

## Fix

### Fix the manifest

```bash
# Fix the data-dir argument
sed -i 's|--data-dir=/var/lib/etcd-broken|--data-dir=/var/lib/etcd|g' /etc/kubernetes/manifests/etcd.yaml

# Fix the volume mount path
sed -i 's|path: /var/lib/etcd-broken|path: /var/lib/etcd|g' /etc/kubernetes/manifests/etcd.yaml
```

Or edit manually:

```bash
vi /etc/kubernetes/manifests/etcd.yaml
# Change /var/lib/etcd-broken to /var/lib/etcd in both locations
# Save and exit
```

### Exit the node

```bash
exit
```

### Wait for recovery

The kubelet will detect the manifest change and restart etcd. This may take 30-60 seconds. Verify:

```bash
kubectl get nodes
```

Once this works, the cluster is recovered.

## Key Concepts

### etcd's Role in Kubernetes

- **Cluster database**: All Kubernetes objects stored here
- **Single source of truth**: API server reads/writes exclusively to etcd
- **Critical dependency**: Without etcd, the API server is useless

### Debugging Without kubectl

When kubectl fails, your debugging toolkit includes:

1. **Node access**: `docker exec` (kind), `ssh` (production)
2. **crictl**: Container runtime interface CLI
3. **journalctl**: System logs including kubelet
4. **Static pod manifests**: `/etc/kubernetes/manifests/`

### crictl Commands Reference

```bash
# List all containers (including exited)
crictl ps -a

# List only running containers
crictl ps

# Check container logs
crictl logs <container-id>

# Inspect container details
crictl inspect <container-id>

# List pod sandboxes
crictl pods

# List images
crictl images
```

### Checking kubelet logs

If crictl doesn't help, check kubelet logs:

```bash
journalctl -u kubelet -f
```

This shows why the kubelet might be failing to start pods.

### Common etcd Failures

| Symptom | Cause | Fix |
|---------|-------|-----|
| etcd won't start | Bad data-dir path | Fix path in manifest |
| etcd crash loop | Corrupted data | Restore from backup |
| etcd won't start | Certificate expired | Renew certificates |
| etcd slow | Disk I/O issues | Check disk performance |
| etcd cluster split | Network partition | Restore connectivity |

## Key Interview Points

1. **etcd is the cluster database** - all state is stored there
2. **When kubectl fails**, use node access (docker exec, ssh) to debug
3. **crictl** is the container CLI inside Kubernetes nodes
4. **Static pods** in `/etc/kubernetes/manifests/` manage control plane
5. **Data directory issues** are a common cause of etcd failures
6. **Kubelet auto-restarts** static pods when manifests are fixed

## Production Considerations

In production:
- etcd should have **regular backups**
- Use **etcd snapshots** for disaster recovery
- Monitor etcd **disk usage** and **latency**
- Consider **etcd clustering** for high availability
- Keep etcd on **fast SSDs**

## Verification

```bash
./verify.sh
```

Expected: Lab 17 PASSED!
