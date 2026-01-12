# etcd

## Core Concepts

### What is etcd?

etcd is a distributed key-value store that serves as the **single source of truth** for all Kubernetes cluster state.

| Aspect | Details |
|--------|---------|
| **Type** | Distributed, consistent key-value store |
| **Protocol** | Raft consensus algorithm |
| **Port** | 2379 (client), 2380 (peer) |
| **Storage** | All cluster state (pods, services, secrets, configmaps, etc.) |

### What etcd Stores

```
/registry/
├── pods/
│   └── <namespace>/<pod-name>
├── services/
│   └── <namespace>/<service-name>
├── secrets/
│   └── <namespace>/<secret-name>
├── deployments/
│   └── <namespace>/<deployment-name>
├── configmaps/
│   └── <namespace>/<configmap-name>
├── nodes/
│   └── <node-name>
└── ... (all Kubernetes objects)
```

**Critical point:** If etcd is lost without backup, **all cluster configuration is lost**.

### etcd in Kubernetes

```
kube-apiserver ────► etcd (port 2379)
      │
      │  Only the API server talks to etcd
      │  All other components go through API server
      ▼
```

**Location in kubeadm clusters:**
- Static pod: `/etc/kubernetes/manifests/etcd.yaml`
- Data directory: `/var/lib/etcd/`
- Certificates: `/etc/kubernetes/pki/etcd/`

## Backup and Restore (Critical for CKA)

### Backup with etcdctl

```bash
# Set API version (required for v3 commands)
export ETCDCTL_API=3

# Full backup command with TLS
etcdctl snapshot save /backup/etcd-snapshot.db \
  --endpoints=https://127.0.0.1:2379 \
  --cacert=/etc/kubernetes/pki/etcd/ca.crt \
  --cert=/etc/kubernetes/pki/etcd/server.crt \
  --key=/etc/kubernetes/pki/etcd/server.key

# Verify the snapshot
etcdctl snapshot status /backup/etcd-snapshot.db --write-out=table
```

**Output of snapshot status:**
```
+----------+----------+------------+------------+
|   HASH   | REVISION | TOTAL KEYS | TOTAL SIZE |
+----------+----------+------------+------------+
| 5d6a8b2e |   184293 |       1234 |     5.2 MB |
+----------+----------+------------+------------+
```

### Finding Certificate Paths

```bash
# Option 1: Check etcd pod manifest
cat /etc/kubernetes/manifests/etcd.yaml | grep -E "(cert|key|ca)"

# Option 2: Check running etcd process
ps aux | grep etcd | grep -E "(cert|key)"

# Option 3: Describe the etcd pod
kubectl describe pod etcd-<node> -n kube-system | grep -E "(cert|key|ca)"
```

**Common certificate paths (kubeadm):**
```
--cacert=/etc/kubernetes/pki/etcd/ca.crt
--cert=/etc/kubernetes/pki/etcd/server.crt
--key=/etc/kubernetes/pki/etcd/server.key
```

### Restore Process

**Important:** Restore creates a new data directory; it doesn't overwrite existing data.

```bash
# Step 1: Stop kube-apiserver (move manifest temporarily)
mv /etc/kubernetes/manifests/kube-apiserver.yaml /tmp/

# Step 2: Restore the snapshot
ETCDCTL_API=3 etcdctl snapshot restore /backup/etcd-snapshot.db \
  --data-dir=/var/lib/etcd-restored

# Step 3: Update etcd manifest to use new data directory
# Edit /etc/kubernetes/manifests/etcd.yaml
# Change: --data-dir=/var/lib/etcd
# To:     --data-dir=/var/lib/etcd-restored
# Also update the hostPath volume to point to /var/lib/etcd-restored

# Step 4: Restart etcd (kubelet will restart it automatically)
# Wait for etcd to be healthy

# Step 5: Restore kube-apiserver
mv /tmp/kube-apiserver.yaml /etc/kubernetes/manifests/
```

### Alternative Restore (Same Directory)

```bash
# Stop API server
mv /etc/kubernetes/manifests/kube-apiserver.yaml /tmp/

# Remove old data
rm -rf /var/lib/etcd/*

# Restore to original location
ETCDCTL_API=3 etcdctl snapshot restore /backup/etcd-snapshot.db \
  --data-dir=/var/lib/etcd

# Restart API server
mv /tmp/kube-apiserver.yaml /etc/kubernetes/manifests/
```

## Cluster Health Checks

```bash
# Set environment variables for convenience
export ETCDCTL_API=3
export ETCDCTL_ENDPOINTS=https://127.0.0.1:2379
export ETCDCTL_CACERT=/etc/kubernetes/pki/etcd/ca.crt
export ETCDCTL_CERT=/etc/kubernetes/pki/etcd/server.crt
export ETCDCTL_KEY=/etc/kubernetes/pki/etcd/server.key

# Check endpoint health
etcdctl endpoint health

# Check endpoint status (shows leader, db size)
etcdctl endpoint status --write-out=table

# Check cluster members (for multi-node etcd)
etcdctl member list --write-out=table

# Check specific metrics
etcdctl endpoint status --write-out=json | jq '.[] | {endpoint, dbSize, leader, raftIndex}'
```

**Healthy output example:**
```
https://127.0.0.1:2379 is healthy: successfully committed proposal: took = 2.456ms
```

## Essential Commands

```bash
# All commands assume ETCDCTL_API=3

# Backup
etcdctl snapshot save /path/to/backup.db \
  --endpoints=https://127.0.0.1:2379 \
  --cacert=/etc/kubernetes/pki/etcd/ca.crt \
  --cert=/etc/kubernetes/pki/etcd/server.crt \
  --key=/etc/kubernetes/pki/etcd/server.key

# Verify backup
etcdctl snapshot status /path/to/backup.db --write-out=table

# Restore (creates new data dir)
etcdctl snapshot restore /path/to/backup.db \
  --data-dir=/var/lib/etcd-new

# Health check
etcdctl endpoint health \
  --endpoints=https://127.0.0.1:2379 \
  --cacert=/etc/kubernetes/pki/etcd/ca.crt \
  --cert=/etc/kubernetes/pki/etcd/server.crt \
  --key=/etc/kubernetes/pki/etcd/server.key

# List members (HA clusters)
etcdctl member list --write-out=table

# Get all keys (debugging)
etcdctl get / --prefix --keys-only | head -20
```

## Interview Questions

**Q: What does etcd store in a Kubernetes cluster?**
> etcd stores all cluster state including pods, services, secrets, configmaps, deployments, RBAC policies, and every other Kubernetes object. It's the single source of truth for the cluster.

**Q: Walk through the etcd backup process.**
> 1. Use `etcdctl snapshot save` with the appropriate TLS certificates (ca.crt, server.crt, server.key). 2. Verify the backup with `etcdctl snapshot status`. 3. Store the backup securely, preferably off-cluster.

**Q: How do you restore etcd from a backup?**
> 1. Stop kube-apiserver by moving its manifest from `/etc/kubernetes/manifests/`. 2. Run `etcdctl snapshot restore` with `--data-dir` pointing to a new directory. 3. Update the etcd manifest to use the new data directory. 4. Restart kube-apiserver by moving the manifest back.

**Q: What happens if etcd becomes unavailable?**
> The API server cannot process any write operations. Read operations may work from cache temporarily, but the cluster is effectively read-only or down. Existing pods continue running but cannot be modified.

**Q: What's the difference between etcd v2 and v3 API?**
> v3 is the current API with better performance and features. Always set `ETCDCTL_API=3` before running etcdctl commands. v2 is deprecated.

**Q: How do you find the etcd certificate paths?**
> Check `/etc/kubernetes/manifests/etcd.yaml` for the static pod configuration, or run `ps aux | grep etcd` to see the running process arguments. Common paths are `/etc/kubernetes/pki/etcd/`.

**Q: What is the Raft consensus algorithm?**
> Raft is how etcd achieves distributed consensus. It elects a leader who handles writes, and followers replicate data. A majority (quorum) must agree for writes to succeed. This is why etcd clusters should have odd numbers of members (3, 5, 7).

## Common Mistakes

| Mistake | Correction |
|---------|------------|
| Forgetting `ETCDCTL_API=3` | Always set `export ETCDCTL_API=3` before commands |
| Wrong certificate paths | Check etcd manifest or process args for correct paths |
| Restoring to same data-dir without stopping etcd | Always stop API server first, use new data-dir |
| Not verifying backup | Always run `etcdctl snapshot status` after backup |
| Missing TLS flags | Include `--cacert`, `--cert`, `--key` for secured etcd |
| Forgetting to update etcd manifest after restore | Update `--data-dir` and volume hostPath |
| Even number of etcd members in HA | Use odd numbers (3, 5) for proper quorum |

## Backup Script Example

```bash
#!/bin/bash
# etcd-backup.sh

BACKUP_DIR="/backup/etcd"
TIMESTAMP=$(date +%Y%m%d-%H%M%S)
BACKUP_FILE="${BACKUP_DIR}/etcd-${TIMESTAMP}.db"

export ETCDCTL_API=3

etcdctl snapshot save "${BACKUP_FILE}" \
  --endpoints=https://127.0.0.1:2379 \
  --cacert=/etc/kubernetes/pki/etcd/ca.crt \
  --cert=/etc/kubernetes/pki/etcd/server.crt \
  --key=/etc/kubernetes/pki/etcd/server.key

if etcdctl snapshot status "${BACKUP_FILE}" > /dev/null 2>&1; then
  echo "Backup successful: ${BACKUP_FILE}"
  # Keep only last 7 backups
  ls -t ${BACKUP_DIR}/etcd-*.db | tail -n +8 | xargs -r rm
else
  echo "Backup FAILED"
  exit 1
fi
```

## etcd Static Pod Manifest

```yaml
# /etc/kubernetes/manifests/etcd.yaml (key sections)
apiVersion: v1
kind: Pod
metadata:
  name: etcd
  namespace: kube-system
spec:
  containers:
  - name: etcd
    image: registry.k8s.io/etcd:3.5.10-0
    command:
    - etcd
    - --advertise-client-urls=https://192.168.1.10:2379
    - --cert-file=/etc/kubernetes/pki/etcd/server.crt
    - --client-cert-auth=true
    - --data-dir=/var/lib/etcd              # <-- Update this for restore
    - --key-file=/etc/kubernetes/pki/etcd/server.key
    - --listen-client-urls=https://127.0.0.1:2379,https://192.168.1.10:2379
    - --listen-peer-urls=https://192.168.1.10:2380
    - --name=controlplane
    - --peer-cert-file=/etc/kubernetes/pki/etcd/peer.crt
    - --peer-key-file=/etc/kubernetes/pki/etcd/peer.key
    - --peer-trusted-ca-file=/etc/kubernetes/pki/etcd/ca.crt
    - --trusted-ca-file=/etc/kubernetes/pki/etcd/ca.crt
    volumeMounts:
    - mountPath: /var/lib/etcd              # <-- Update this for restore
      name: etcd-data
    - mountPath: /etc/kubernetes/pki/etcd
      name: etcd-certs
  hostNetwork: true
  volumes:
  - hostPath:
      path: /var/lib/etcd                   # <-- Update this for restore
      type: DirectoryOrCreate
    name: etcd-data
  - hostPath:
      path: /etc/kubernetes/pki/etcd
      type: DirectoryOrCreate
    name: etcd-certs
```

## Quick Reference Card

| Operation | Command |
|-----------|---------|
| Backup | `etcdctl snapshot save /backup/snap.db --endpoints=... --cacert=... --cert=... --key=...` |
| Verify | `etcdctl snapshot status /backup/snap.db --write-out=table` |
| Restore | `etcdctl snapshot restore /backup/snap.db --data-dir=/var/lib/etcd-new` |
| Health | `etcdctl endpoint health --endpoints=... --cacert=... --cert=... --key=...` |
| Members | `etcdctl member list --write-out=table` |
| Status | `etcdctl endpoint status --write-out=table` |
