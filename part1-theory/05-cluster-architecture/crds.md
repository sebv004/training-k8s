# Custom Resource Definitions (CRDs)

## Core Concepts

### What are CRDs?

CRDs extend the Kubernetes API to create custom resources. They allow you to define new resource types that behave like built-in resources (pods, services, etc.).

| Aspect | Details |
|--------|---------|
| **Purpose** | Extend Kubernetes API with custom resources |
| **Storage** | Stored in etcd like built-in resources |
| **API Access** | Full kubectl support (get, describe, create, delete) |
| **Validation** | OpenAPI v3 schema validation |
| **Use Cases** | Operators, platform extensions, application configs |

### CRD vs Custom Resource

```
CRD (CustomResourceDefinition)     Custom Resource (CR)
─────────────────────────────      ─────────────────────
Defines the schema                 Instance of the schema
Like a class definition            Like an object instance
Created once                       Created many times
API: customresourcedefinitions     API: <plural>.<group>
```

**Example:**
- CRD: Defines "Database" resource with spec fields
- CR: Creates "my-postgres" Database with specific config

## Creating a CRD

### Basic CRD Definition

```yaml
apiVersion: apiextensions.k8s.io/v1
kind: CustomResourceDefinition
metadata:
  name: databases.stable.example.com    # plural.group
spec:
  group: stable.example.com             # API group
  names:
    plural: databases                   # URL path: /apis/group/version/databases
    singular: database                  # kubectl get database
    kind: Database                      # Resource kind in YAML
    shortNames:
    - db                                # kubectl get db
  scope: Namespaced                     # or Cluster
  versions:
  - name: v1
    served: true                        # Enable this version
    storage: true                       # Store in this version
    schema:
      openAPIV3Schema:
        type: object
        properties:
          spec:
            type: object
            required:
            - engine
            properties:
              engine:
                type: string
                enum: ["postgres", "mysql", "mongodb"]
              version:
                type: string
              replicas:
                type: integer
                minimum: 1
                maximum: 5
                default: 1
          status:
            type: object
            properties:
              phase:
                type: string
              message:
                type: string
    subresources:
      status: {}                        # Enable /status subresource
    additionalPrinterColumns:           # kubectl get output
    - name: Engine
      type: string
      jsonPath: .spec.engine
    - name: Replicas
      type: integer
      jsonPath: .spec.replicas
    - name: Age
      type: date
      jsonPath: .metadata.creationTimestamp
```

### Create a Custom Resource

```yaml
apiVersion: stable.example.com/v1
kind: Database
metadata:
  name: my-postgres
  namespace: default
spec:
  engine: postgres
  version: "15.2"
  replicas: 3
```

## CRD Components

### Naming Convention

```
metadata.name: <plural>.<group>
Example: databases.stable.example.com
```

| Field | Example | Purpose |
|-------|---------|---------|
| `group` | stable.example.com | API group for the resource |
| `plural` | databases | URL path, kubectl commands |
| `singular` | database | Display name |
| `kind` | Database | YAML kind field |
| `shortNames` | db | Abbreviated names |

### Scope

| Scope | Meaning |
|-------|---------|
| `Namespaced` | Resource exists within namespaces |
| `Cluster` | Resource is cluster-wide (like nodes) |

### Versions

```yaml
versions:
- name: v1
  served: true      # API endpoint active
  storage: true     # Stored in etcd (only one can be true)
- name: v1beta1
  served: true      # Can still read/write
  storage: false    # Not the storage version
  deprecated: true  # Mark as deprecated
```

### Schema Validation

```yaml
schema:
  openAPIV3Schema:
    type: object
    properties:
      spec:
        type: object
        required:
        - field1
        properties:
          field1:
            type: string
            pattern: "^[a-z]+$"
          field2:
            type: integer
            minimum: 1
            maximum: 100
          field3:
            type: array
            items:
              type: string
          field4:
            type: object
            additionalProperties:
              type: string
```

### Subresources

```yaml
subresources:
  status: {}         # Enable /status endpoint
  scale:             # Enable /scale endpoint
    specReplicasPath: .spec.replicas
    statusReplicasPath: .status.replicas
```

**Status subresource:**
- Separate endpoint for status updates
- Main resource updates ignore status field
- Controllers update status independently

### Printer Columns

```yaml
additionalPrinterColumns:
- name: Engine
  type: string
  jsonPath: .spec.engine
- name: Phase
  type: string
  jsonPath: .status.phase
- name: Age
  type: date
  jsonPath: .metadata.creationTimestamp
```

## Custom Controllers

CRDs define the schema, but controllers implement the behavior.

### Controller Pattern

```
┌─────────────┐     Watch     ┌───────────────┐
│   Custom    │◄──────────────│   Controller  │
│   Resource  │               │               │
│             │  Reconcile    │ - Watch CRs   │
│ spec:       │───────────────│ - Compare     │
│   desired   │               │ - Take action │
│             │               │ - Update      │
│ status:     │◄──────────────│   status      │
│   actual    │               │               │
└─────────────┘               └───────────────┘
```

### Reconciliation Loop

1. Watch for custom resource changes
2. Compare desired state (spec) with actual state
3. Take actions to reach desired state
4. Update status to reflect actual state
5. Repeat

### Operator Frameworks

| Framework | Language | Notes |
|-----------|----------|-------|
| **Kubebuilder** | Go | CNCF project, recommended |
| **Operator SDK** | Go, Ansible, Helm | Red Hat, includes OLM |
| **Metacontroller** | Any (webhooks) | Declarative, simpler |
| **KUDO** | YAML | Declarative operators |

## When to Use CRDs

**Good use cases:**
- Operators for stateful applications (databases, message queues)
- Platform extensions (GitOps, CI/CD)
- Configuration management (certificates, policies)
- Abstracting complex resource combinations

**Consider alternatives:**
- ConfigMaps - for simple configuration
- Aggregated APIs - for complex validation/defaulting
- Helm charts - for packaged applications

## Essential Commands

```bash
# CRD management
kubectl get crd
kubectl get crd databases.stable.example.com -o yaml
kubectl describe crd databases.stable.example.com
kubectl delete crd databases.stable.example.com  # Also deletes all CRs!

# Custom resource operations
kubectl get databases                    # or kubectl get db
kubectl get databases -o wide
kubectl describe database my-postgres
kubectl get database my-postgres -o yaml

# Create/delete
kubectl apply -f database-crd.yaml
kubectl apply -f my-database.yaml
kubectl delete database my-postgres

# Check API resources
kubectl api-resources | grep databases
kubectl api-versions | grep stable.example.com
```

## Interview Questions

**Q: What is a Custom Resource Definition?**
> A CRD extends the Kubernetes API by defining a new resource type. Once created, users can create custom resources (CRs) of that type, which are stored in etcd and accessed via kubectl like built-in resources.

**Q: What's the difference between a CRD and a Custom Resource?**
> A CRD is the schema definition (like a class), while a Custom Resource is an instance of that schema (like an object). You create one CRD, then create many CRs based on it.

**Q: What happens when you delete a CRD?**
> All custom resources of that type are also deleted. This is a cascading delete, so be careful when removing CRDs in production.

**Q: What is a controller in the context of CRDs?**
> A controller watches custom resources and takes actions to make actual state match desired state. CRDs define the schema; controllers implement the behavior. Together, they form an Operator.

**Q: What is the purpose of the status subresource?**
> The status subresource provides a separate API endpoint for updating status. This separates user-defined desired state (spec) from controller-managed actual state (status).

**Q: When should you use a CRD vs a ConfigMap?**
> Use CRDs when you need structured validation, kubectl integration, watch capabilities, or when building an operator. Use ConfigMaps for simple key-value configuration.

## Common Mistakes

| Mistake | Correction |
|---------|------------|
| Wrong CRD name format | Must be `<plural>.<group>` |
| Deleting CRD without considering CRs | All CRs are deleted with the CRD |
| Missing `storage: true` version | Exactly one version must be storage version |
| No schema validation | Always define openAPIV3Schema |
| Cluster scope when namespaced needed | Choose scope carefully |
| Forgetting short names | Makes kubectl usage easier |
| Not enabling status subresource | Controllers need separate status updates |

## YAML Examples

### Minimal CRD

```yaml
apiVersion: apiextensions.k8s.io/v1
kind: CustomResourceDefinition
metadata:
  name: myresources.example.com
spec:
  group: example.com
  names:
    plural: myresources
    singular: myresource
    kind: MyResource
  scope: Namespaced
  versions:
  - name: v1
    served: true
    storage: true
    schema:
      openAPIV3Schema:
        type: object
        properties:
          spec:
            type: object
```

### CRD with Validation

```yaml
apiVersion: apiextensions.k8s.io/v1
kind: CustomResourceDefinition
metadata:
  name: certificates.cert.example.com
spec:
  group: cert.example.com
  names:
    plural: certificates
    singular: certificate
    kind: Certificate
    shortNames:
    - cert
  scope: Namespaced
  versions:
  - name: v1
    served: true
    storage: true
    schema:
      openAPIV3Schema:
        type: object
        required:
        - spec
        properties:
          spec:
            type: object
            required:
            - secretName
            - dnsNames
            properties:
              secretName:
                type: string
                pattern: "^[a-z0-9-]+$"
              dnsNames:
                type: array
                minItems: 1
                items:
                  type: string
              renewBefore:
                type: string
                default: "720h"
          status:
            type: object
            properties:
              conditions:
                type: array
                items:
                  type: object
                  properties:
                    type:
                      type: string
                    status:
                      type: string
                    reason:
                      type: string
    subresources:
      status: {}
    additionalPrinterColumns:
    - name: Secret
      type: string
      jsonPath: .spec.secretName
    - name: Ready
      type: string
      jsonPath: .status.conditions[?(@.type=="Ready")].status
```

### Custom Resource Instance

```yaml
apiVersion: cert.example.com/v1
kind: Certificate
metadata:
  name: my-app-cert
  namespace: default
spec:
  secretName: my-app-tls
  dnsNames:
  - myapp.example.com
  - www.myapp.example.com
  renewBefore: "360h"
```

## Popular CRDs in the Wild

| CRD | Project | Purpose |
|-----|---------|---------|
| Certificate | cert-manager | TLS certificate automation |
| VirtualService | Istio | Traffic routing |
| PostgresCluster | CrunchyData | PostgreSQL operator |
| PrometheusRule | Prometheus Operator | Alerting rules |
| Issuer | cert-manager | Certificate issuers |
