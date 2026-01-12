# Network Policies

NetworkPolicies control traffic flow between pods. By default, all pods can communicate with all other pods. NetworkPolicies add restrictions.

## Key Concepts

1. **Additive**: Multiple policies combine (union of allowed traffic)
2. **Namespaced**: Policies only affect pods in their namespace
3. **CNI dependent**: Requires CNI that supports NetworkPolicy (Calico, Cilium, Weave). Flannel doesn't support them.
4. **Default allow**: Without any policy, all traffic is allowed

## Default Deny Patterns

### Deny All Ingress

```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: deny-all-ingress
  namespace: default
spec:
  podSelector: {}  # Selects all pods in namespace
  policyTypes:
    - Ingress
  # No ingress rules = deny all ingress
```

### Deny All Egress

```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: deny-all-egress
  namespace: default
spec:
  podSelector: {}
  policyTypes:
    - Egress
  # No egress rules = deny all egress
```

### Deny All (Both Directions)

```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: deny-all
  namespace: default
spec:
  podSelector: {}
  policyTypes:
    - Ingress
    - Egress
```

## Allowing Traffic

### Allow Specific Pod Ingress

```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: allow-frontend-to-backend
spec:
  podSelector:
    matchLabels:
      app: backend  # Policy applies to backend pods
  policyTypes:
    - Ingress
  ingress:
    - from:
        - podSelector:
            matchLabels:
              app: frontend  # Allow from frontend pods
      ports:
        - protocol: TCP
          port: 8080
```

### Allow from Namespace

```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: allow-from-monitoring
  namespace: production
spec:
  podSelector: {}  # All pods in production namespace
  policyTypes:
    - Ingress
  ingress:
    - from:
        - namespaceSelector:
            matchLabels:
              name: monitoring  # Allow from monitoring namespace
```

**Important**: Namespace needs the label. Apply it:
```bash
kubectl label namespace monitoring name=monitoring
```

### Allow from Namespace AND Pod (AND logic)

```yaml
ingress:
  - from:
      - namespaceSelector:
          matchLabels:
            name: monitoring
        podSelector:
          matchLabels:
            app: prometheus
```

Both conditions must match (AND).

### Allow from Namespace OR Pod (OR logic)

```yaml
ingress:
  - from:
      - namespaceSelector:
          matchLabels:
            name: monitoring
      - podSelector:
          matchLabels:
            app: prometheus
```

Separate list items = OR. Either condition allows traffic.

### Allow from CIDR Block

```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: allow-external
spec:
  podSelector:
    matchLabels:
      app: api
  policyTypes:
    - Ingress
  ingress:
    - from:
        - ipBlock:
            cidr: 10.0.0.0/8
            except:
              - 10.0.1.0/24  # Exclude this range
```

## Egress Rules

### Allow DNS (Essential)

When using deny-all egress, you usually need to allow DNS:

```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: allow-dns
spec:
  podSelector: {}
  policyTypes:
    - Egress
  egress:
    - to:
        - namespaceSelector: {}
          podSelector:
            matchLabels:
              k8s-app: kube-dns
      ports:
        - protocol: UDP
          port: 53
        - protocol: TCP
          port: 53
```

### Allow Egress to Specific Service

```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: backend-egress
spec:
  podSelector:
    matchLabels:
      app: backend
  policyTypes:
    - Egress
  egress:
    - to:
        - podSelector:
            matchLabels:
              app: database
      ports:
        - protocol: TCP
          port: 5432
```

## Common Patterns

### Microservice Isolation

```yaml
# Allow frontend to backend only
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: backend-policy
spec:
  podSelector:
    matchLabels:
      tier: backend
  policyTypes:
    - Ingress
  ingress:
    - from:
        - podSelector:
            matchLabels:
              tier: frontend
      ports:
        - port: 8080
```

### Database Protection

```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: db-policy
spec:
  podSelector:
    matchLabels:
      app: postgres
  policyTypes:
    - Ingress
  ingress:
    - from:
        - podSelector:
            matchLabels:
              access: database
      ports:
        - port: 5432
```

## Interview Questions

**Q: What happens if no NetworkPolicy selects a pod?**
- All traffic is allowed (default allow behavior)

**Q: What happens if a policy selects a pod but has no ingress rules?**
- All ingress traffic is denied to that pod

**Q: How do you allow traffic from any namespace?**
- Use empty namespaceSelector: `namespaceSelector: {}`

**Q: Are NetworkPolicies namespaced?**
- Yes. A policy in namespace A only affects pods in namespace A.

**Q: What's the difference between podSelector in spec vs in ingress.from?**
- `spec.podSelector`: Which pods this policy applies TO
- `ingress.from.podSelector`: Which pods can send traffic

**Q: Do NetworkPolicies work with all CNIs?**
- No. Requires CNI support (Calico, Cilium, Weave). Flannel doesn't support them.

## Common Mistakes

1. **Forgetting DNS egress**: Deny-all egress breaks DNS. Allow port 53.
2. **AND vs OR confusion**: Same `from` block = AND. Separate `from` items = OR.
3. **Namespace labels**: `namespaceSelector` requires labels on namespace objects
4. **CNI support**: Policies have no effect if CNI doesn't support them
5. **Forgetting policyTypes**: Without explicit `policyTypes`, only ingress rules are enforced if you have ingress rules, only egress if you have egress rules

## Quick Reference

```bash
# List all network policies
kubectl get networkpolicy -A

# Describe policy
kubectl describe networkpolicy <name>

# Test connectivity
kubectl exec -it <source-pod> -- curl <dest-service>:<port>

# Label namespace for selector
kubectl label namespace <name> <key>=<value>

# Check if CNI supports NetworkPolicy
# (Try creating a deny-all policy and test connectivity)
```

## Debugging Checklist

1. **CNI supports NetworkPolicy?** (Calico, Cilium, Weave - yes. Flannel - no)
2. **Policy in correct namespace?** (Policies are namespaced)
3. **podSelector matches target pods?** (Check labels)
4. **from/to selectors match sources?** (Check pod/namespace labels)
5. **Ports specified correctly?** (Protocol and port number)
6. **DNS allowed for egress?** (Port 53 UDP/TCP)
