# Storage Classes

StorageClasses enable dynamic provisioning of PersistentVolumes. Instead of admins pre-creating PVs, a StorageClass automatically provisions storage when a PVC is created.

## How Dynamic Provisioning Works

```
1. PVC created with storageClassName
              |
              v
2. StorageClass controller sees unbound PVC
              |
              v
3. Provisioner creates actual storage (cloud disk, NFS export, etc.)
              |
              v
4. PV automatically created and bound to PVC
              |
              v
5. Pod can use PVC immediately
```

## StorageClass Spec

```yaml
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata:
  name: fast-ssd
  annotations:
    storageclass.kubernetes.io/is-default-class: "true"  # Optional
provisioner: kubernetes.io/aws-ebs
parameters:
  type: gp3
  iopsPerGB: "10"
reclaimPolicy: Delete
allowVolumeExpansion: true
volumeBindingMode: WaitForFirstConsumer
mountOptions:
  - debug
```

## Key Fields

### provisioner

Determines which volume plugin provisions the storage.

**Common provisioners:**
| Provider | Provisioner |
|----------|-------------|
| AWS EBS | kubernetes.io/aws-ebs |
| GCE PD | kubernetes.io/gce-pd |
| Azure Disk | kubernetes.io/azure-disk |
| Azure File | kubernetes.io/azure-file |
| vSphere | kubernetes.io/vsphere-volume |
| Local | kubernetes.io/no-provisioner |
| NFS (external) | varies (e.g., nfs-subdir-external-provisioner) |
| Ceph RBD | rbd.csi.ceph.com |
| CSI drivers | driver-specific |

**kubernetes.io/no-provisioner**: For local volumes; no dynamic provisioning, but allows delaying binding.

### parameters

Provisioner-specific settings passed when creating volumes.

**AWS EBS example:**
```yaml
parameters:
  type: gp3          # gp2, gp3, io1, io2, st1, sc1
  iopsPerGB: "10"    # For io1/io2
  encrypted: "true"
  kmsKeyId: "arn:aws:kms:..."
```

**GCE PD example:**
```yaml
parameters:
  type: pd-ssd       # pd-standard, pd-ssd, pd-balanced
  replication-type: regional-pd
```

### reclaimPolicy

What happens when PVC is deleted. Inherited by dynamically provisioned PVs.

| Policy | Behavior |
|--------|----------|
| Delete | PV and storage deleted (default) |
| Retain | PV retained with data |

### volumeBindingMode

When to bind PVC to PV.

| Mode | Behavior |
|------|----------|
| Immediate | Bind as soon as PVC created (default) |
| WaitForFirstConsumer | Wait until pod using PVC is scheduled |

**WaitForFirstConsumer advantages:**
- PV created in same zone as pod (important for zonal storage like EBS)
- Prevents binding to PV in wrong topology
- Required for local volumes

```yaml
volumeBindingMode: WaitForFirstConsumer
```

### allowVolumeExpansion

Enable PVC size increases.

```yaml
allowVolumeExpansion: true
```

**Supported by most cloud providers.** Expansion is online for many (no pod restart needed).

### mountOptions

Filesystem mount options.

```yaml
mountOptions:
  - hard
  - nfsvers=4.1
```

**Not validated:** Invalid options cause mount failure at pod startup.

## Default StorageClass

Mark one StorageClass as default. PVCs without explicit storageClassName use it.

```yaml
metadata:
  annotations:
    storageclass.kubernetes.io/is-default-class: "true"
```

**Check default:**
```bash
kubectl get sc
# NAME                 PROVISIONER             RECLAIMPOLICY   VOLUMEBINDINGMODE      ALLOWVOLUMEEXPANSION
# standard (default)   kubernetes.io/gce-pd    Delete          WaitForFirstConsumer   true
```

**Multiple defaults:** First one wins (undefined behavior, avoid this).

**No default:** PVCs without storageClassName stay Pending.

## Using StorageClass in PVC

### Explicit StorageClass

```yaml
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: fast-storage
spec:
  accessModes: [ReadWriteOnce]
  storageClassName: fast-ssd    # Use specific class
  resources:
    requests:
      storage: 10Gi
```

### Default StorageClass

```yaml
spec:
  storageClassName: ""    # Empty string = no class (static provisioning only)
  # vs
  # storageClassName not specified = use default class
```

**Important distinction:**
- `storageClassName: ""` - Explicitly no class, only bind to PV with no class
- storageClassName omitted - Use default StorageClass

## Local Volumes with StorageClass

Local volumes don't support dynamic provisioning, but StorageClass enables `WaitForFirstConsumer` binding.

```yaml
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata:
  name: local-storage
provisioner: kubernetes.io/no-provisioner
volumeBindingMode: WaitForFirstConsumer
---
apiVersion: v1
kind: PersistentVolume
metadata:
  name: local-pv
spec:
  capacity:
    storage: 100Gi
  accessModes: [ReadWriteOnce]
  storageClassName: local-storage
  local:
    path: /mnt/disks/ssd1
  nodeAffinity:
    required:
      nodeSelectorTerms:
      - matchExpressions:
        - key: kubernetes.io/hostname
          operator: In
          values: [worker-1]
```

## CSI Drivers

Container Storage Interface (CSI) is the standard for storage plugins.

**CSI advantages:**
- Out-of-tree plugins (not part of Kubernetes core)
- Independent release cycle
- Standardized interface
- Supports snapshots, cloning, expansion

**Example CSI StorageClass:**
```yaml
apiVersion: storage.k8s.io/v1
kind: StorageClass
metadata:
  name: ebs-csi
provisioner: ebs.csi.aws.com
parameters:
  type: gp3
  encrypted: "true"
volumeBindingMode: WaitForFirstConsumer
allowVolumeExpansion: true
```

## Volume Snapshots (CSI)

Create point-in-time copies of volumes.

```yaml
# VolumeSnapshotClass (like StorageClass for snapshots)
apiVersion: snapshot.storage.k8s.io/v1
kind: VolumeSnapshotClass
metadata:
  name: csi-snapclass
driver: ebs.csi.aws.com
deletionPolicy: Delete
---
# Create snapshot
apiVersion: snapshot.storage.k8s.io/v1
kind: VolumeSnapshot
metadata:
  name: my-snapshot
spec:
  volumeSnapshotClassName: csi-snapclass
  source:
    persistentVolumeClaimName: my-pvc
---
# Restore from snapshot
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: restored-pvc
spec:
  dataSource:
    name: my-snapshot
    kind: VolumeSnapshot
    apiGroup: snapshot.storage.k8s.io
  accessModes: [ReadWriteOnce]
  resources:
    requests:
      storage: 10Gi
```

## Interview Questions

**Q: What is a StorageClass?**
- API object that describes storage "classes" available in the cluster
- Enables dynamic provisioning of PVs
- Defines provisioner, parameters, reclaim policy, and binding mode

**Q: What's the difference between Immediate and WaitForFirstConsumer binding modes?**
- Immediate: PV created/bound as soon as PVC exists
- WaitForFirstConsumer: Waits until pod using PVC is scheduled
- WaitForFirstConsumer ensures PV is provisioned in correct topology (zone)

**Q: How do you make a StorageClass the default?**
- Add annotation `storageclass.kubernetes.io/is-default-class: "true"`
- Only one should be default
- PVCs without explicit storageClassName use it

**Q: What happens if no default StorageClass exists and PVC doesn't specify one?**
- PVC stays in Pending state
- No dynamic provisioning occurs
- Must either set storageClassName or create default class

**Q: How do you prevent a PVC from using dynamic provisioning?**
- Set `storageClassName: ""` (empty string)
- This forces static binding only

**Q: Can you change a StorageClass after PVC is created?**
- No, storageClassName is immutable on PVC
- Must delete and recreate PVC

**Q: What's the relationship between StorageClass and reclaimPolicy on PV?**
- Dynamically provisioned PVs inherit reclaimPolicy from StorageClass
- Can be changed on PV after creation
- Static PVs have their own reclaimPolicy

## Common Mistakes

1. **Wrong binding mode with zonal storage**: Using Immediate with EBS can provision in wrong zone

2. **Missing default class**: PVCs without storageClassName stay Pending

3. **Invalid provisioner**: Typo in provisioner name causes silent failure

4. **Parameter errors**: Wrong parameters cause provisioning failure (not validated until PVC created)

5. **Expecting expansion without enabling it**: Must set `allowVolumeExpansion: true`

6. **Confusing "" vs omitted**: Empty string means no class, omitted means default class

## Quick Reference

```bash
# List StorageClasses
kubectl get sc
kubectl get storageclass

# Describe StorageClass
kubectl describe sc <name>

# Check default
kubectl get sc -o jsonpath='{.items[?(@.metadata.annotations.storageclass\.kubernetes\.io/is-default-class=="true")].metadata.name}'

# Create StorageClass from YAML
kubectl apply -f storageclass.yaml

# Check which provisioner is being used
kubectl get sc <name> -o jsonpath='{.provisioner}'

# Watch PVC provisioning
kubectl get pvc -w

# Check provisioning events
kubectl get events --field-selector reason=ProvisioningSucceeded
kubectl get events --field-selector reason=ProvisioningFailed
```
