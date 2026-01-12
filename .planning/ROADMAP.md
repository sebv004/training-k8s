# Roadmap: K8s Interview Training

## Overview

Build a comprehensive Kubernetes interview preparation program in four phases: establish the project foundation and lab framework, create concise theory refresh content covering all CKA domains, develop 15 realistic hands-on troubleshooting scenarios, then validate everything works end-to-end.

## Domain Expertise

None

## Phases

**Phase Numbering:**
- Integer phases (1, 2, 3): Planned milestone work
- Decimal phases (2.1, 2.2): Urgent insertions (marked with INSERTED)

Decimal phases appear between their surrounding integers in numeric order.

- [x] **Phase 1: Foundation** - Project structure, kind environment, lab framework
- [x] **Phase 2: CKA Theory Refresh** - Written content covering all CKA domains
- [x] **Phase 3: Support Case Labs** - 15 hands-on troubleshooting scenarios
- [x] **Phase 4: Polish & Validation** - Testing all labs, final documentation

## Phase Details

### Phase 1: Foundation
**Goal**: Establish project structure, kind cluster configuration, and reusable lab framework (setup/teardown scripts)
**Depends on**: Nothing (first phase)
**Research**: Unlikely (established patterns for kind and bash scripting)
**Plans**: TBD

Plans:
- [x] 01-01: Project structure and documentation framework
- [x] 01-02: Kind cluster configuration and helper scripts
- [x] 01-03: Lab framework (setup/teardown/verify patterns)

### Phase 2: CKA Theory Refresh
**Goal**: Create concise, scannable written content covering all 6 CKA curriculum domains
**Depends on**: Phase 1
**Research**: Likely (verify current CKA curriculum)
**Research topics**: Current CKA exam domains, common interview questions, key concepts per domain
**Plans**: TBD

Plans:
- [x] 02-01: Workloads & Scheduling content
- [x] 02-02: Networking content (Services, Ingress, NetworkPolicies, DNS)
- [x] 02-03: Storage content (PV, PVC, StorageClasses)
- [x] 02-04: Security content (RBAC, ServiceAccounts, SecurityContexts)
- [x] 02-05: Cluster Architecture content (etcd, control plane, kubelet)
- [x] 02-06: Troubleshooting fundamentals content

### Phase 3: Support Case Labs
**Goal**: Build 15 distinct, realistic troubleshooting scenarios with setup scripts and solution guides
**Depends on**: Phase 1 (lab framework), Phase 2 (theory provides context)
**Research**: Likely (identify most interview-relevant failure modes)
**Research topics**: Common K8s failure patterns in interviews, realistic support case scenarios, failure mode categories
**Plans**: TBD

Plans:
- [x] 03-01: Pod failure scenarios (CrashLoopBackOff, ImagePull, resource limits)
- [x] 03-02: Networking scenarios (Service connectivity, DNS, NetworkPolicy blocks)
- [x] 03-03: Storage scenarios (PVC pending, mount failures, permissions)
- [x] 03-04: RBAC scenarios (permission denied, ServiceAccount issues)
- [x] 03-05: Scheduling scenarios (node affinity, taints/tolerations, resource constraints)

### Phase 4: Polish & Validation
**Goal**: Test all 15 labs end-to-end, ensure documentation is complete and clear
**Depends on**: Phase 3
**Research**: Unlikely (internal testing and documentation)
**Plans**: TBD

Plans:
- [x] 04-01: Lab validation (run all scenarios, verify solutions work)
- [x] 04-02: Documentation review and completion

## Progress

**Execution Order:**
Phases execute in numeric order: 1 → 2 → 3 → 4

| Phase | Plans Complete | Status | Completed |
|-------|----------------|--------|-----------|
| 1. Foundation | 3/3 | Complete | 2026-01-12 |
| 2. CKA Theory Refresh | 6/6 | Complete | 2026-01-12 |
| 3. Support Case Labs | 5/5 | Complete | 2026-01-12 |
| 4. Polish & Validation | 2/2 | Complete | 2026-01-12 |
