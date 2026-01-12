# Storage

**CKA Exam Weight: 10%**

This domain covers Kubernetes storage concepts including volumes, persistent storage, and dynamic provisioning. Storage questions test understanding of how stateful applications persist data across pod restarts and rescheduling.

## Topics

| Topic | File | Key Concepts |
|-------|------|--------------|
| Volumes | [volumes.md](volumes.md) | emptyDir, hostPath, configMap, secret, projected, lifecycle |
| Persistent Volumes | [persistent-volumes.md](persistent-volumes.md) | PV/PVC model, access modes, reclaim policies, binding |
| Storage Classes | [storage-classes.md](storage-classes.md) | Dynamic provisioning, provisioners, volume expansion |
| Troubleshooting | [troubleshooting.md](troubleshooting.md) | PVC pending, mount failures, permissions |

## Quick Navigation

- **"What volume type should I use?"** -> [volumes.md](volumes.md)
- **"How do PV and PVC bind?"** -> [persistent-volumes.md](persistent-volumes.md#binding)
- **"Setting up dynamic provisioning"** -> [storage-classes.md](storage-classes.md)
- **"PVC stuck in Pending"** -> [troubleshooting.md](troubleshooting.md#pvc-pending-issues)
- **"Mount permission denied"** -> [troubleshooting.md](troubleshooting.md#permission-issues)

## Study Tips

1. **Understand the PV/PVC abstraction**: PVs are cluster resources, PVCs are namespace-scoped requests. This decoupling is key to Kubernetes storage design.

2. **Know access modes cold**: RWO (single node), ROX (read-only many), RWX (read-write many). Not all storage backends support all modes.

3. **Binding is automatic but specific**: PVCs bind to PVs based on capacity, access mode, StorageClass, and selectors. Know what causes binding failures.

4. **Dynamic vs static provisioning**: Most production clusters use dynamic provisioning via StorageClasses. Know when static PVs are still needed.

5. **Reclaim policies matter**: `Delete` removes data when PVC is deleted (default for dynamic). `Retain` keeps data but PV must be manually reclaimed.

6. **Common interview pattern**: "PVC is stuck in Pending" - be ready to walk through the debugging checklist.

## Essential Commands

```bash
# List storage resources
kubectl get pv
kubectl get pvc -A
kubectl get sc

# Detailed information
kubectl describe pv <pv-name>
kubectl describe pvc <pvc-name>

# Check what's using storage
kubectl get pods -o json | jq '.items[] | select(.spec.volumes[].persistentVolumeClaim) | .metadata.name'

# Create PVC from YAML
kubectl apply -f pvc.yaml

# Delete PVC (careful with Retain policy PVs)
kubectl delete pvc <pvc-name>

# Check StorageClass details
kubectl describe sc <sc-name>
```
