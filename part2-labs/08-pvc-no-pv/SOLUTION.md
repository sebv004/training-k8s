# Solution: Lab 08 - PVC Pending (No Matching PV)

## Root Cause

The PVC is configured with `storageClassName: ""` (empty string), which means it requires **static provisioning**. With static provisioning, you must manually create a PersistentVolume (PV) that matches the PVC's requirements. Since no PV exists, the PVC stays Pending forever.

## Diagnosis Steps

### 1. Check pod status

```bash
kubectl get pods -n lab-08
```

Output shows pods in `Pending` state:
```
NAME                   READY   STATUS    RESTARTS   AGE
app-xxxxx-yyyyy        0/1     Pending   0          2m
```

### 2. Describe the pod

```bash
kubectl describe pod -l app=data-processor -n lab-08
```

Look at Events section:
```
Events:
  Warning  FailedScheduling  pod/app-xxx  0/1 nodes are available:
  1 pod has unbound immediate PersistentVolumeClaims.
```

This tells us the pod can't be scheduled because of a PVC issue.

### 3. Check PVC status (key step!)

```bash
kubectl get pvc -n lab-08
```

Output shows PVC in `Pending` state:
```
NAME         STATUS    VOLUME   CAPACITY   ACCESS MODES   STORAGECLASS   AGE
data-claim   Pending                                                     2m
```

Note: No STORAGECLASS shown - this is significant!

### 4. Describe the PVC for details

```bash
kubectl describe pvc data-claim -n lab-08
```

Key information:
```
Status:          Pending
StorageClass:
Access Modes:
...
Events:
  Normal  FailedBinding  persistentvolumeclaim/data-claim
  no persistent volumes available for this claim and no storage class is set
```

The empty StorageClass means no dynamic provisioning will occur.

### 5. Check available StorageClasses

```bash
kubectl get storageclass
```

Output shows available classes:
```
NAME                 PROVISIONER             RECLAIMPOLICY   VOLUMEBINDINGMODE
standard (default)   rancher.io/local-path   Delete          WaitForFirstConsumer
```

## Fix

There are two approaches to fix this:

### Option 1: Enable dynamic provisioning (Recommended)

Change the PVC to use the default StorageClass:

```bash
kubectl patch pvc data-claim -n lab-08 --type='json' -p='[
  {"op": "remove", "path": "/spec/storageClassName"}
]'
```

Or delete and recreate:

```bash
kubectl delete pvc data-claim -n lab-08
kubectl apply -f - <<EOF
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: data-claim
  namespace: lab-08
spec:
  accessModes:
    - ReadWriteOnce
  storageClassName: standard
  resources:
    requests:
      storage: 10Gi
EOF
```

### Option 2: Create a matching PV (Static provisioning)

Create a PV that matches the PVC requirements:

```bash
kubectl apply -f - <<EOF
apiVersion: v1
kind: PersistentVolume
metadata:
  name: lab-08-pv
spec:
  capacity:
    storage: 10Gi
  accessModes:
    - ReadWriteOnce
  storageClassName: ""
  hostPath:
    path: /tmp/lab-08-data
EOF
```

The PV will automatically bind to the PVC because:
- Capacity >= PVC request (10Gi)
- Access modes match (ReadWriteOnce)
- StorageClass matches (both empty)

## Understanding storageClassName

| Value | Behavior |
|-------|----------|
| `storageClassName: standard` | Use "standard" StorageClass for dynamic provisioning |
| `storageClassName: ""` | **No** dynamic provisioning - requires manual PV |
| (field omitted) | Use default StorageClass if one exists |

## Why This Happened

Common causes:
- Manifest copied from environment with pre-provisioned storage
- Misunderstanding of static vs dynamic provisioning
- Typo or empty string instead of valid StorageClass name

## Key Interview Points

1. **PVC Pending** usually means no PV matches OR dynamic provisioning failed
2. **storageClassName: ""** explicitly disables dynamic provisioning
3. **kubectl describe pvc** shows why binding failed
4. Know the difference between static and dynamic provisioning
5. Check available StorageClasses with `kubectl get storageclass`

## Verification

```bash
./verify.sh
```

Expected: Lab 08 PASSED!
