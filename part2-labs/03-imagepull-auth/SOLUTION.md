# Solution: Lab 03 - ImagePullBackOff (Registry Authentication)

## Root Cause

The deployment references an image from a private registry (`private-registry.example.com/app:v1`) but no `imagePullSecrets` are configured. Kubernetes cannot authenticate with the private registry to pull the image.

## Diagnosis Steps

### 1. Check pod status

```bash
kubectl get pods -n lab-03
```

Output shows pods stuck in `ImagePullBackOff` or `ErrImagePull`:
```
NAME                           READY   STATUS             RESTARTS   AGE
private-app-xxxxx-yyyyy        0/1     ImagePullBackOff   0          2m
```

Note: Unlike CrashLoopBackOff, there are **0 restarts** - the pod never started.

### 2. Describe the pod (key step!)

```bash
kubectl describe pod -l app=private-app -n lab-03
```

Look at the **Events** section at the bottom:
```
Events:
  Type     Reason     Age   From               Message
  ----     ------     ----  ----               -------
  Normal   Scheduled  2m    default-scheduler  Successfully assigned...
  Normal   Pulling    2m    kubelet            Pulling image "private-registry.example.com/app:v1"
  Warning  Failed     2m    kubelet            Failed to pull image "private-registry.example.com/app:v1":
           rpc error: code = Unknown desc = failed to pull and unpack image:
           failed to resolve reference: pull access denied, repository does not exist or may require authorization
  Warning  Failed     2m    kubelet            Error: ErrImagePull
  Normal   BackOff    1m    kubelet            Back-off pulling image...
  Warning  Failed     1m    kubelet            Error: ImagePullBackOff
```

Key message: **"repository does not exist or may require authorization"**

### 3. Check the deployment's image and imagePullSecrets

```bash
kubectl get deployment private-app -n lab-03 -o yaml | grep -A 5 "image:"
```

Shows:
```yaml
image: private-registry.example.com/app:v1
```

```bash
kubectl get deployment private-app -n lab-03 -o yaml | grep imagePullSecrets
```

Shows nothing - no imagePullSecrets configured!

## Fix

For this lab, the quickest fix is to change to a public image. In production, you'd create proper registry credentials.

### Option 1: Change to public image (lab fix)

```bash
kubectl set image deployment/private-app private-app=nginx:1.25 -n lab-03
```

### Option 2: Create imagePullSecret (production fix)

If you had real credentials for the private registry:

```bash
# Create the secret
kubectl create secret docker-registry regcred \
  --docker-server=private-registry.example.com \
  --docker-username=myuser \
  --docker-password=mypassword \
  -n lab-03

# Patch the deployment to use it
kubectl patch deployment private-app -n lab-03 --type='json' -p='[
  {"op": "add", "path": "/spec/template/spec/imagePullSecrets", "value": [{"name": "regcred"}]}
]'
```

### Option 3: Edit deployment directly

```bash
kubectl edit deployment private-app -n lab-03
```

Change:
```yaml
spec:
  template:
    spec:
      containers:
      - image: nginx:1.25  # Change from private-registry.example.com/app:v1
```

Or add imagePullSecrets if you have credentials:
```yaml
spec:
  template:
    spec:
      imagePullSecrets:
      - name: regcred
      containers:
      - image: private-registry.example.com/app:v1
```

## Why This Happened

Common causes of ImagePullBackOff:
- Private registry requires authentication, no secret created
- imagePullSecrets not added to pod spec
- Secret exists but in wrong namespace (secrets are namespaced!)
- Credentials expired or revoked
- Image name typo (image doesn't exist)
- Network can't reach registry (firewall, DNS)

## Key Interview Points

1. **ImagePullBackOff** = Kubernetes can't pull the container image
2. **ErrImagePull** = First failure, **ImagePullBackOff** = subsequent retries with backoff
3. Check `kubectl describe pod` **Events** for the actual error message
4. **imagePullSecrets** must be in the same namespace as the pod
5. For public images (Docker Hub), no credentials needed for pulls
6. Private registries need docker-registry type secrets

## ImagePullBackOff vs ErrImagePull

| Status | Meaning |
|--------|---------|
| ErrImagePull | First attempt to pull image failed |
| ImagePullBackOff | Retrying with exponential backoff |

The backoff increases: 10s, 20s, 40s, up to 5 minutes between retries.

## Verification

```bash
./verify.sh
```

Expected: Lab 03 PASSED!
