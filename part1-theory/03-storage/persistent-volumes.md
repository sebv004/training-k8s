# Persistent Volumes

Persistent Volumes (PV) and Persistent Volume Claims (PVC) provide an abstraction layer between storage provisioning and storage consumption. This decouples "how storage is provided" from "how storage is used."

## The PV/PVC Model

```
Cluster Admin                    Developer
     |                              |
     v                              v
+----------+                 +----------+
|    PV    |  <-- binds -->  |   PVC    |
+----------+                 +----------+
     ^                              ^
     |                              |
 Provision                      Request
 (static or                    (namespace
  dynamic)                      scoped)
```

**PersistentVolume (PV)**: Cluster-scoped resource representing actual storage
**PersistentVolumeClaim (PVC)**: Namespace-scoped request for storage

## PersistentVolume Spec

```yaml
apiVersion: v1
kind: PersistentVolume
metadata:
  name: pv-example
spec:
  capacity:
    storage: 10Gi
  accessModes:
    - ReadWriteOnce
  persistentVolumeReclaimPolicy: Retain
  storageClassName: manual
  # Storage backend specific:
  hostPath:
    path: /mnt/data
```

### Access Modes

| Mode | Abbreviation | Description |
|------|--------------|-------------|
| ReadWriteOnce | RWO | Read-write by single node |
| ReadOnlyMany | ROX | Read-only by many nodes |
| ReadWriteMany | RWX | Read-write by many nodes |
| ReadWriteOncePod | RWOP | Read-write by single pod (1.22+) |

**Important:** Access modes are about nodes, not pods (except RWOP). Multiple pods on same node can use RWO.

**Not all storage supports all modes:**
| Storage Type | RWO | ROX | RWX |
|--------------|-----|-----|-----|
| AWS EBS | Yes | No | No |
| GCE PD | Yes | Yes | No |
| Azure Disk | Yes | No | No |
| NFS | Yes | Yes | Yes |
| CephFS | Yes | Yes | Yes |

### Reclaim Policies

What happens when PVC is deleted:

| Policy | Behavior | Use Case |
|--------|----------|----------|
| Retain | PV keeps data, requires manual cleanup | Critical data, manual migration |
| Delete | PV and underlying storage deleted | Ephemeral data, dynamic provisioning |
| Recycle | Deprecated. Basic scrub (`rm -rf /volume/*`) | Legacy only |

**Default for dynamic provisioning:** Delete
**Changing policy:** Can be changed on existing PV

```bash
kubectl patch pv pv-name -p '{"spec":{"persistentVolumeReclaimPolicy":"Retain"}}'
```

### Volume Modes

| Mode | Description |
|------|-------------|
| Filesystem | Default. Mounts as directory |
| Block | Raw block device (no filesystem) |

```yaml
spec:
  volumeMode: Block  # or Filesystem (default)
```

## PersistentVolumeClaim Spec

```yaml
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: pvc-example
  namespace: default
spec:
  accessModes:
    - ReadWriteOnce
  resources:
    requests:
      storage: 5Gi
  storageClassName: manual  # Must match PV or be empty for default
  # Optional: select specific PV
  selector:
    matchLabels:
      type: ssd
```

## Binding {#binding}

PVC binds to PV when **all** conditions match:

1. **Capacity**: PV capacity >= PVC request
2. **Access modes**: PV supports requested modes
3. **StorageClass**: PV and PVC have same storageClassName
4. **Selector**: PV labels match PVC selector (if specified)
5. **Volume mode**: PV and PVC have same volumeMode

### Binding Flow

```
PVC Created (Pending)
        |
        v
Control loop searches for matching PV
        |
        +-- No match --> Stays Pending
        |                (or triggers dynamic provisioning)
        |
        +-- Match found --> Binds (Bound)
                              |
                              v
                        PV marked as Bound
                        PVC can be used by Pod
```

### Pre-binding (Reserve PV for specific PVC)

Set `claimRef` on PV to reserve it:

```yaml
# On PV
spec:
  claimRef:
    name: my-pvc
    namespace: default
```

## Using PVC in Pods

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: app
spec:
  containers:
  - name: app
    image: nginx
    volumeMounts:
    - name: storage
      mountPath: /data
  volumes:
  - name: storage
    persistentVolumeClaim:
      claimName: pvc-example
```

## PV/PVC Lifecycle States

### PV Status

| Status | Description |
|--------|-------------|
| Available | Free, not yet bound |
| Bound | Bound to a PVC |
| Released | PVC deleted, data retained, not available for new claim |
| Failed | Automatic reclamation failed |

### PVC Status

| Status | Description |
|--------|-------------|
| Pending | Waiting for PV to bind |
| Bound | Bound to a PV |
| Lost | Bound PV no longer exists |

## Static vs Dynamic Provisioning

### Static Provisioning

Admin pre-creates PVs, PVCs bind to existing PVs.

```yaml
# Admin creates PV
apiVersion: v1
kind: PersistentVolume
metadata:
  name: static-pv
spec:
  capacity:
    storage: 10Gi
  accessModes: [ReadWriteOnce]
  storageClassName: ""  # Empty = no StorageClass
  nfs:
    server: nfs.example.com
    path: /exports/data
---
# Developer creates PVC
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: static-pvc
spec:
  accessModes: [ReadWriteOnce]
  resources:
    requests:
      storage: 5Gi
  storageClassName: ""  # Match PV's empty class
```

### Dynamic Provisioning

StorageClass automatically provisions PV when PVC is created. See [storage-classes.md](storage-classes.md).

## Expanding PVCs

Requirements:
- StorageClass must have `allowVolumeExpansion: true`
- Not all volume types support expansion
- Can only increase size, never shrink

```bash
# Edit PVC to increase size
kubectl patch pvc my-pvc -p '{"spec":{"resources":{"requests":{"storage":"20Gi"}}}}'
```

**Filesystem expansion**: Most filesystems expanded automatically. For some, pod restart required.

## Interview Questions

**Q: What's the difference between PV and PVC?**
- PV: Cluster resource representing actual storage (like a Node)
- PVC: Namespace request for storage (like a Pod requesting Node resources)
- PV is provisioned by admin, PVC is created by developers

**Q: Explain the PV/PVC binding process.**
- PVC is created with requirements (size, access mode, StorageClass)
- Control loop finds matching PV with sufficient capacity
- If found, both are marked Bound; if not, PVC stays Pending
- With dynamic provisioning, new PV is created automatically

**Q: What happens when you delete a PVC with Retain policy?**
- PVC is deleted
- PV moves to Released state (not Available)
- Data is preserved but PV cannot be reused by new PVC
- Admin must manually clean up and reset PV or delete it

**Q: How do you manually reclaim a Released PV?**
1. Delete the PV: `kubectl delete pv <name>`
2. Clean up data on external storage manually
3. Recreate PV (or let dynamic provisioning handle it)

**Q: Can multiple pods use the same PVC?**
- Yes, if they're on the same node (for RWO)
- Yes, on any node (for RWX)
- Only for read (ROX) if multiple pods on different nodes need read access

**Q: What's RWOP and when would you use it?**
- ReadWriteOncePod: Only one pod can mount read-write
- Stricter than RWO (which allows multiple pods on same node)
- Use for databases or apps that must have exclusive access

**Q: Why would a PVC stay in Pending?**
- No PV matches requirements
- No default StorageClass for dynamic provisioning
- StorageClass provisioner not working
- Requested capacity exceeds available PV sizes

## Common Mistakes

1. **Mismatched StorageClass**: PVC and PV must have identical storageClassName

2. **Access mode mismatch**: Requesting RWX on storage that only supports RWO

3. **Forgetting namespace**: PVCs are namespaced, PVs are not

4. **Capacity confusion**: PVC gets *at least* requested size, not exactly

5. **Released vs Available**: Released PV requires manual intervention to reuse

6. **Deleting PVC before pod**: Pod using PVC must be deleted first

## Quick Reference

```bash
# List persistent volumes
kubectl get pv
kubectl get pv -o wide  # Shows claim and StorageClass

# List persistent volume claims
kubectl get pvc
kubectl get pvc -A  # All namespaces

# Describe binding details
kubectl describe pv <pv-name>
kubectl describe pvc <pvc-name>

# Check what PV a PVC is bound to
kubectl get pvc <name> -o jsonpath='{.spec.volumeName}'

# Check what PVC is using a PV
kubectl get pv <name> -o jsonpath='{.spec.claimRef.name}'

# Create PVC imperatively (from YAML is more common)
kubectl apply -f - <<EOF
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: my-pvc
spec:
  accessModes: [ReadWriteOnce]
  resources:
    requests:
      storage: 1Gi
EOF

# Force delete stuck PVC
kubectl delete pvc <name> --grace-period=0 --force
```
