# Storage Troubleshooting

Common storage issues and how to diagnose them. This guide covers the most frequent problems you'll encounter with Kubernetes storage.

## PVC Pending Issues {#pvc-pending-issues}

PVC stuck in `Pending` is the most common storage problem.

### Diagnostic Steps

```bash
# Check PVC status
kubectl get pvc <name>

# Get detailed information
kubectl describe pvc <name>

# Check events for provisioning failures
kubectl get events --field-selector involvedObject.name=<pvc-name>
```

### Common Causes and Solutions

#### 1. No Matching PV (Static Provisioning)

**Symptom:** `no persistent volumes available for this claim`

**Check:**
```bash
kubectl get pv
kubectl describe pvc <name>  # Check requested size, access mode, class
```

**Causes:**
- No PV with sufficient capacity
- Access mode mismatch (PVC wants RWX, PV only supports RWO)
- StorageClass mismatch (PVC and PV have different classes)
- All suitable PVs already bound

**Solutions:**
- Create PV matching PVC requirements
- Adjust PVC to match available PV
- Check if PV storageClassName matches PVC

#### 2. No Default StorageClass (Dynamic Provisioning)

**Symptom:** PVC pending, no provisioning events

**Check:**
```bash
kubectl get sc
# Look for (default) marker
```

**Solution:**
```bash
# Set default StorageClass
kubectl patch sc <name> -p '{"metadata":{"annotations":{"storageclass.kubernetes.io/is-default-class":"true"}}}'

# Or specify storageClassName explicitly in PVC
```

#### 3. Provisioner Not Working

**Symptom:** `waiting for a volume to be created`

**Check:**
```bash
# Check provisioner pods
kubectl get pods -n kube-system | grep -E "csi|provisioner|ebs|storage"

# Check provisioner logs
kubectl logs -n kube-system <provisioner-pod>

# Check StorageClass provisioner name
kubectl get sc <name> -o jsonpath='{.provisioner}'
```

**Common issues:**
- Provisioner pod not running
- Provisioner missing permissions (RBAC)
- Cloud credentials not configured
- Quota exceeded in cloud provider

#### 4. WaitForFirstConsumer Binding Mode

**Symptom:** PVC pending, waiting for consumer

**Check:**
```bash
kubectl get sc <class> -o jsonpath='{.volumeBindingMode}'
# Output: WaitForFirstConsumer
```

**This is expected behavior.** PVC binds when a pod using it is scheduled.

**If pod exists but PVC still pending:**
- Pod may be pending (check `kubectl get pods`)
- Pod may be scheduled to node where storage can't be provisioned

#### 5. Quota Exceeded

**Symptom:** Provisioning fails with quota error in events

**Check:**
```bash
kubectl describe pvc <name>
# Look for events mentioning quota
```

**Solutions:**
- Request quota increase from cloud provider
- Delete unused PVCs/PVs
- Use smaller volume size

## Mount Failures

Pod running but volume not mounting correctly.

### Diagnostic Steps

```bash
# Check pod status
kubectl describe pod <name>

# Look for mount-related events
kubectl get events --field-selector involvedObject.name=<pod-name>

# Check node's kubelet logs (on the node)
journalctl -u kubelet | grep -i mount
```

### Common Causes

#### 1. Volume Already Mounted (Multi-Attach Error)

**Symptom:** `Multi-Attach error for volume`

**Cause:** Volume is RWO and already attached to another node.

**Check:**
```bash
# Find what's using the PV
kubectl get pods -A -o json | jq '.items[] | select(.spec.volumes[].persistentVolumeClaim.claimName=="<pvc-name>") | .metadata.name'
```

**Solutions:**
- Delete pod using the volume
- Use RWX storage if multiple pods need simultaneous access
- Ensure old pod is fully terminated before new pod starts

#### 2. Node Cannot Access Storage

**Symptom:** `Unable to attach or mount volumes`

**Causes:**
- Wrong availability zone (EBS in us-east-1a, pod on node in us-east-1b)
- Network connectivity issues to storage
- CSI driver not installed on node

**For zone issues with WaitForFirstConsumer:**
```yaml
volumeBindingMode: WaitForFirstConsumer  # Ensures PV created in pod's zone
```

#### 3. Filesystem Corruption

**Symptom:** `wrong fs type, bad option, bad superblock`

**Solutions:**
- Check if volume was formatted correctly
- Try reformatting (data loss warning)
- Use fsck on the volume (requires detaching)

#### 4. CSI Driver Issues

**Symptom:** `CSI driver not ready`

**Check:**
```bash
# Check CSI driver pods
kubectl get pods -n kube-system | grep csi

# Check CSI driver status
kubectl get csidrivers
kubectl describe csidriver <name>
```

## Permission Issues {#permission-issues}

Pod can mount volume but application cannot read/write.

### Diagnostic Steps

```bash
# Check filesystem permissions inside pod
kubectl exec -it <pod> -- ls -la /mount/path

# Check what user the container runs as
kubectl exec -it <pod> -- id

# Check securityContext
kubectl get pod <name> -o yaml | grep -A10 securityContext
```

### Common Causes and Solutions

#### 1. Wrong File Ownership

**Symptom:** `Permission denied` when writing to volume

**Cause:** Volume files owned by root, container runs as non-root.

**Solution 1: Init container to fix permissions**
```yaml
initContainers:
- name: fix-permissions
  image: busybox
  command: ["sh", "-c", "chown -R 1000:1000 /data"]
  volumeMounts:
  - name: data
    mountPath: /data
  securityContext:
    runAsUser: 0
```

**Solution 2: Use fsGroup in securityContext**
```yaml
spec:
  securityContext:
    fsGroup: 1000    # GID applied to mounted volumes
  containers:
  - name: app
    securityContext:
      runAsUser: 1000
```

#### 2. Read-Only Filesystem

**Symptom:** `Read-only file system`

**Check:**
```bash
kubectl get pod <name> -o yaml | grep -A5 volumeMounts
# Look for readOnly: true
```

**Also check PVC access mode** - if ROX, it's read-only by design.

#### 3. SELinux / AppArmor Blocking Access

**Symptom:** Permission denied despite correct POSIX permissions

**Solution for SELinux:**
```yaml
securityContext:
  seLinuxOptions:
    level: "s0:c123,c456"
```

Or use volume mount option:
```yaml
volumeMounts:
- name: data
  mountPath: /data
  mountPropagation: HostToContainer
```

## Capacity Issues

Volume running out of space or not getting expected size.

### Diagnostic Steps

```bash
# Check PVC capacity
kubectl get pvc <name> -o jsonpath='{.spec.resources.requests.storage}'
kubectl get pvc <name> -o jsonpath='{.status.capacity.storage}'

# Check actual usage from inside pod
kubectl exec -it <pod> -- df -h /mount/path
```

### Common Issues

#### 1. PV Larger Than Requested

**Not a problem.** PVC gets *at least* requested size. PV may be larger due to minimum volume sizes (e.g., AWS EBS minimum 1Gi).

#### 2. Volume Full

**Solutions:**
- Clean up data in the volume
- Expand PVC (if StorageClass allows)
- Resize volume manually (cloud console) then update PVC

#### 3. Expansion Not Working

**Check:**
```bash
kubectl get sc <class> -o jsonpath='{.allowVolumeExpansion}'
```

**If false:** StorageClass doesn't allow expansion. Must recreate with new size.

**If expansion stuck:**
```bash
kubectl describe pvc <name>
# Look for conditions: FileSystemResizePending
```

May need to restart pod for filesystem expansion.

## Data Loss Scenarios

### Accidental PVC Deletion

If `reclaimPolicy: Delete`:
- PV and data are deleted immediately
- No recovery possible without backups

**Prevention:**
```bash
# Change reclaim policy to Retain
kubectl patch pv <pv-name> -p '{"spec":{"persistentVolumeReclaimPolicy":"Retain"}}'
```

### Released PV with Important Data

PV in `Released` state means PVC was deleted but data retained.

**To reuse the data:**
1. Note the volume details (cloud disk ID, NFS path, etc.)
2. Delete the Released PV: `kubectl delete pv <name>`
3. Create new PV pointing to same storage
4. Create new PVC to bind to it

## Debugging Checklist

```bash
# 1. Check PVC status and events
kubectl describe pvc <name>

# 2. Check PV status (if exists)
kubectl describe pv <pv-name>

# 3. Check pod events
kubectl describe pod <pod-name>

# 4. Check StorageClass
kubectl get sc
kubectl describe sc <class>

# 5. Check provisioner
kubectl get pods -n kube-system | grep -i storage
kubectl get pods -n kube-system | grep -i csi

# 6. Check node status
kubectl describe node <node> | grep -A10 "Conditions"

# 7. Check CSI driver
kubectl get csidrivers
kubectl get csinodes

# 8. Test mount from inside pod
kubectl exec -it <pod> -- df -h
kubectl exec -it <pod> -- ls -la /mount/path
```

## Interview Questions

**Q: A PVC has been Pending for 10 minutes. Walk through your debugging process.**
1. `kubectl describe pvc` - check events and conditions
2. Verify StorageClass exists and has correct provisioner
3. Check if provisioner pods are running
4. For WaitForFirstConsumer, check if pod exists and is scheduled
5. Check cloud provider quotas and permissions
6. Check node capacity if using local storage

**Q: Pod fails with "Multi-Attach error". What's happening and how do you fix it?**
- Volume is RWO and attached to another node
- Previous pod may still be terminating
- Fix: Wait for old pod to fully terminate, or delete it forcefully
- Prevention: Use RWX storage type or ensure only one pod uses the PVC

**Q: Volume mounts but application can't write. What do you check?**
1. Check container's runAsUser vs file ownership
2. Check PVC access mode (ROX is read-only)
3. Check volumeMount readOnly setting
4. Check fsGroup in pod securityContext
5. Verify underlying storage isn't full

**Q: How do you recover data from a "Released" PV?**
- Data is still on underlying storage
- Delete the PV object
- Create new PV pointing to same storage
- Create PVC to bind to it
- Note: With Delete policy, data would already be gone

## Common Mistakes

1. **Ignoring events**: `kubectl describe` events tell you exactly what's wrong

2. **Zone mismatch**: EBS/PD volumes are zonal; use WaitForFirstConsumer

3. **Forgetting fsGroup**: Essential for non-root containers writing to volumes

4. **Deleting PVC before pod**: Pod must be deleted first to release mount

5. **Assuming expansion is automatic**: StorageClass must enable it, may need pod restart

6. **Not checking provisioner logs**: When dynamic provisioning fails, provisioner logs have details
