# Solution: Lab 09 - PVC Pending (Wrong StorageClass)

## Root Cause

The PVC requests a StorageClass named `fast-ssd` which doesn't exist in this cluster. When a PVC requests a non-existent StorageClass, no provisioner can create the PV, and the PVC stays Pending indefinitely.

## Diagnosis Steps

### 1. Check pod status

```bash
kubectl get pods -n lab-09
```

Output shows pods in `Pending` state:
```
NAME                        READY   STATUS    RESTARTS   AGE
database-xxxxx-yyyyy        0/1     Pending   0          2m
```

### 2. Describe the pod

```bash
kubectl describe pod -l app=database -n lab-09
```

Events show:
```
Events:
  Warning  FailedScheduling  pod/database-xxx  0/1 nodes are available:
  1 pod has unbound immediate PersistentVolumeClaims.
```

### 3. Check PVC status (key step!)

```bash
kubectl get pvc -n lab-09
```

Output shows PVC in `Pending` state:
```
NAME         STATUS    VOLUME   CAPACITY   ACCESS MODES   STORAGECLASS   AGE
db-storage   Pending                                      fast-ssd       2m
```

Note the StorageClass is `fast-ssd`.

### 4. Describe the PVC for the error

```bash
kubectl describe pvc db-storage -n lab-09
```

Look at Events:
```
Events:
  Warning  ProvisioningFailed  persistentvolumeclaim/db-storage
  storageclass.storage.k8s.io "fast-ssd" not found
```

This is the smoking gun - the requested StorageClass doesn't exist.

### 5. Check available StorageClasses

```bash
kubectl get storageclass
```

Output shows what's available:
```
NAME                 PROVISIONER             RECLAIMPOLICY   VOLUMEBINDINGMODE
standard (default)   rancher.io/local-path   Delete          WaitForFirstConsumer
```

The `fast-ssd` class doesn't exist. Only `standard` is available.

## Fix

Change the PVC to use an existing StorageClass.

### Option 1: Delete and recreate with correct StorageClass

```bash
# Delete the existing PVC
kubectl delete pvc db-storage -n lab-09

# Create with correct StorageClass
kubectl apply -f - <<EOF
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: db-storage
  namespace: lab-09
spec:
  accessModes:
    - ReadWriteOnce
  storageClassName: standard
  resources:
    requests:
      storage: 5Gi
EOF
```

### Option 2: Use the default StorageClass

If you omit `storageClassName`, the default StorageClass is used:

```bash
kubectl delete pvc db-storage -n lab-09

kubectl apply -f - <<EOF
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: db-storage
  namespace: lab-09
spec:
  accessModes:
    - ReadWriteOnce
  resources:
    requests:
      storage: 5Gi
EOF
```

**Note:** You cannot patch `storageClassName` on an existing PVC - you must delete and recreate.

## Understanding StorageClasses

StorageClasses provide a way to describe different "classes" of storage:

| Field | Purpose |
|-------|---------|
| `provisioner` | What creates the PV (e.g., AWS EBS, GCE PD, local-path) |
| `reclaimPolicy` | What happens when PVC is deleted (Delete/Retain) |
| `volumeBindingMode` | When to provision (Immediate/WaitForFirstConsumer) |

### Common StorageClass Issues

1. **Wrong name**: Copied from another cluster/environment
2. **Cloud-specific**: Used `gp2` (AWS) in GCP or on-prem cluster
3. **Case sensitivity**: StorageClass names are case-sensitive

## Why This Happened

Common causes:
- YAML files copied from a different cluster with different StorageClasses
- StorageClass was renamed or removed
- Using cloud provider storage class in a non-cloud environment
- Typo in StorageClass name

## Key Interview Points

1. **PVC Pending** + specific StorageClass = check if that class exists
2. **kubectl get storageclass** shows available classes
3. **kubectl describe pvc** shows provisioning errors
4. StorageClass names are cluster-specific - don't assume they exist everywhere
5. You CANNOT change storageClassName on existing PVC - must delete and recreate

## Verification

```bash
./verify.sh
```

Expected: Lab 09 PASSED!
