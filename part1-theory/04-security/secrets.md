# Secrets

## Core Concepts

### What are Secrets?

Secrets store sensitive data (passwords, tokens, keys) separately from pod specs and container images. Key characteristics:
- Base64-encoded (not encrypted by default)
- Stored in etcd
- Can be encrypted at rest (requires configuration)
- Mounted as files or exposed as environment variables

### Secret Types

| Type | Description |
|------|-------------|
| `Opaque` | Generic/arbitrary data (default) |
| `kubernetes.io/tls` | TLS certificate and key |
| `kubernetes.io/dockerconfigjson` | Docker registry credentials |
| `kubernetes.io/basic-auth` | Basic authentication |
| `kubernetes.io/ssh-auth` | SSH authentication |
| `kubernetes.io/service-account-token` | ServiceAccount token |

### Creating Secrets

**From literals:**
```bash
kubectl create secret generic db-creds \
  --from-literal=username=admin \
  --from-literal=password=secret123
```

**From files:**
```bash
kubectl create secret generic ssh-key \
  --from-file=id_rsa=/path/to/key \
  --from-file=id_rsa.pub=/path/to/key.pub
```

**TLS secret:**
```bash
kubectl create secret tls my-tls \
  --cert=path/to/cert.crt \
  --key=path/to/cert.key
```

**Docker registry secret:**
```bash
kubectl create secret docker-registry regcred \
  --docker-server=registry.example.com \
  --docker-username=user \
  --docker-password=pass \
  --docker-email=user@example.com
```

**From YAML (data must be base64-encoded):**
```yaml
apiVersion: v1
kind: Secret
metadata:
  name: db-creds
type: Opaque
data:
  username: YWRtaW4=        # echo -n "admin" | base64
  password: c2VjcmV0MTIz    # echo -n "secret123" | base64
```

**From YAML (stringData - plain text):**
```yaml
apiVersion: v1
kind: Secret
metadata:
  name: db-creds
type: Opaque
stringData:                   # Plain text - Kubernetes encodes it
  username: admin
  password: secret123
```

### Mounting Secrets as Files

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: secret-pod
spec:
  containers:
  - name: app
    image: nginx
    volumeMounts:
    - name: secret-volume
      mountPath: /etc/secrets
      readOnly: true
  volumes:
  - name: secret-volume
    secret:
      secretName: db-creds
      # Optional: set permissions
      defaultMode: 0400
```

**Result:** Files created at `/etc/secrets/username` and `/etc/secrets/password`

**Mount specific keys:**
```yaml
volumes:
- name: secret-volume
  secret:
    secretName: db-creds
    items:
    - key: password
      path: db-password      # Mount only password as /etc/secrets/db-password
```

### Secrets as Environment Variables

**All keys:**
```yaml
spec:
  containers:
  - name: app
    image: nginx
    envFrom:
    - secretRef:
        name: db-creds       # All keys become env vars
```

**Specific keys:**
```yaml
spec:
  containers:
  - name: app
    image: nginx
    env:
    - name: DB_PASSWORD
      valueFrom:
        secretKeyRef:
          name: db-creds
          key: password
```

### Secret Updates

**Volume-mounted secrets:**
- Updates propagate automatically (kubelet sync period)
- Delay: up to 1 minute + cache TTL
- Uses symbolic links for atomic updates

**Environment variable secrets:**
- **NOT updated** when secret changes
- Requires pod restart to pick up new values

### Encryption at Rest

By default, secrets are stored unencrypted in etcd. To enable encryption:

1. Create EncryptionConfiguration:
```yaml
apiVersion: apiserver.config.k8s.io/v1
kind: EncryptionConfiguration
resources:
- resources:
  - secrets
  providers:
  - aescbc:
      keys:
      - name: key1
        secret: <base64-encoded-32-byte-key>
  - identity: {}    # Fallback for reading unencrypted
```

2. Configure API server with `--encryption-provider-config`

3. Encrypt existing secrets:
```bash
kubectl get secrets --all-namespaces -o json | kubectl replace -f -
```

### Immutable Secrets

```yaml
apiVersion: v1
kind: Secret
metadata:
  name: immutable-secret
immutable: true              # Cannot be modified after creation
data:
  api-key: bXlzZWNyZXRrZXk=
```

**Benefits:**
- Protection from accidental modification
- Performance improvement (no watches needed)
- Must delete and recreate to change

## Essential Commands

```bash
# Create secrets
kubectl create secret generic my-secret --from-literal=key=value
kubectl create secret generic my-secret --from-file=./config.json
kubectl create secret tls my-tls --cert=tls.crt --key=tls.key
kubectl create secret docker-registry reg --docker-server=x --docker-username=y --docker-password=z

# List secrets
kubectl get secrets
kubectl get secrets -A

# View secret (encoded)
kubectl get secret my-secret -o yaml

# Decode secret value
kubectl get secret my-secret -o jsonpath='{.data.password}' | base64 -d

# Describe secret (shows keys, not values)
kubectl describe secret my-secret

# Edit secret
kubectl edit secret my-secret

# Delete secret
kubectl delete secret my-secret

# Base64 encode/decode
echo -n "mypassword" | base64           # Encode
echo "bXlwYXNzd29yZA==" | base64 -d     # Decode
```

## Interview Questions

**Q: Are Kubernetes secrets encrypted?**
> By default, no. Secrets are base64-encoded (not encrypted) and stored in etcd. Encryption at rest requires explicit configuration with an EncryptionConfiguration. Always enable etcd encryption in production.

**Q: What's the difference between base64 encoding and encryption?**
> Base64 is encoding (reversible by anyone), encryption requires a key to decrypt. Base64 provides no security—it's just a data format. Secrets need encryption at rest for actual protection.

**Q: How do you mount a secret in a pod?**
> Two ways: (1) As files via a volume mount—creates files at the mount path. (2) As environment variables using `envFrom` or `valueFrom.secretKeyRef`.

**Q: Do mounted secrets update automatically?**
> Volume-mounted secrets update automatically (with some delay). Environment variable secrets do NOT update—pod must be restarted.

**Q: What's the difference between `data` and `stringData` in a Secret?**
> `data` requires base64-encoded values. `stringData` accepts plain text—Kubernetes encodes it automatically. `stringData` is write-only and converts to `data` on save.

**Q: How do you create a TLS secret?**
> `kubectl create secret tls my-tls --cert=path/to/cert --key=path/to/key`. Creates a secret with `tls.crt` and `tls.key` keys.

**Q: What are immutable secrets?**
> Secrets with `immutable: true` cannot be modified after creation. They must be deleted and recreated to change. This prevents accidental modification and improves performance.

## Common Mistakes

| Mistake | Correction |
|---------|------------|
| Thinking base64 = encrypted | Base64 is encoding, not encryption. Enable encryption at rest |
| Using `echo` without `-n` | `echo -n "value"` prevents trailing newline in base64 |
| Expecting env vars to update | Environment variable secrets require pod restart |
| Committing secrets to git | Use sealed-secrets, external-secrets, or vault |
| Forgetting readOnly on mounts | Always set `readOnly: true` on secret volume mounts |
| Wrong secret type | Use appropriate type (tls, docker-registry) for validation |
| Hardcoding secrets in pod spec | Always use Secret objects, never inline sensitive data |

## Common Patterns

### Database Credentials
```yaml
apiVersion: v1
kind: Secret
metadata:
  name: db-creds
type: Opaque
stringData:
  DB_HOST: mysql.default.svc
  DB_USER: appuser
  DB_PASSWORD: supersecret
---
apiVersion: v1
kind: Pod
metadata:
  name: app
spec:
  containers:
  - name: app
    image: myapp:latest
    envFrom:
    - secretRef:
        name: db-creds
```

### TLS for Ingress
```yaml
apiVersion: v1
kind: Secret
metadata:
  name: tls-secret
type: kubernetes.io/tls
data:
  tls.crt: <base64-cert>
  tls.key: <base64-key>
---
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: my-ingress
spec:
  tls:
  - hosts:
    - myapp.example.com
    secretName: tls-secret
  rules:
  - host: myapp.example.com
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: my-service
            port:
              number: 80
```

### Private Registry Image Pull
```yaml
apiVersion: v1
kind: Secret
metadata:
  name: regcred
type: kubernetes.io/dockerconfigjson
data:
  .dockerconfigjson: <base64-encoded-docker-config>
---
apiVersion: v1
kind: Pod
metadata:
  name: private-image-pod
spec:
  imagePullSecrets:
  - name: regcred
  containers:
  - name: app
    image: registry.example.com/myapp:latest
```

### Mounting Specific Secret Keys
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
    - name: certs
      mountPath: /etc/ssl/private
      readOnly: true
  volumes:
  - name: certs
    secret:
      secretName: tls-secret
      items:
      - key: tls.crt
        path: cert.pem
      - key: tls.key
        path: key.pem
        mode: 0400         # Restrictive permissions for key
```

## Quick Reference

| Task | Command |
|------|---------|
| Create from literal | `kubectl create secret generic s --from-literal=k=v` |
| Create from file | `kubectl create secret generic s --from-file=./file` |
| Create TLS | `kubectl create secret tls s --cert=c --key=k` |
| Decode value | `kubectl get secret s -o jsonpath='{.data.key}' \| base64 -d` |
| View keys only | `kubectl describe secret s` |
| Edit secret | `kubectl edit secret s` |
