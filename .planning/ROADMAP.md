# Roadmap: K8s Interview Training

## Milestones

- [v1.0 MVP](milestones/v1.0-ROADMAP.md) - Phases 1-4 (16 plans) - SHIPPED 2026-01-12
- [v1.1 Advanced Infrastructure Labs](milestones/v1.1-ROADMAP.md) - Phases 5-6 - IN PROGRESS

## Current Milestone: v1.1 Advanced Infrastructure Labs

### Phase 5: Advanced Infrastructure Labs

**Goal:** Build 5 advanced troubleshooting scenarios focusing on node issues and control plane problems
**Depends on:** Phase 3-4 (lab framework and validation patterns)
**Plans:** 2 plans (5 labs total)

Plans:
- [x] 05-01: Control Plane Labs (labs 16-17: scheduler manifest error, etcd failure)
- [x] 05-02: Node & Network Labs (labs 18-20: kubelet issue, kube-proxy failure, node failure)

**Labs:**
- Lab 16: Scheduler static pod manifest error
- Lab 17: etcd static pod failure
- Lab 18: Worker node NotReady (kubelet stopped)
- Lab 19: kube-proxy failure (service routing broken)
- Lab 20: Worker node complete failure (docker stop)

### Phase 6: Validate Labs on KIND

**Goal:** Test and verify labs 15-20 work correctly on local KIND cluster
**Depends on:** Phase 5
**Plans:** 1 plan

Plans:
- [x] 06-01: Extend validate-labs.sh and run full validation

**Details:**
- Extend validate-labs.sh with fix commands for labs 16-20
- Run full validation suite to verify all 21 labs work correctly
- Each lab cycle: setup (broken) → fix → verify (pass) → teardown

### Phase 7: Kubeadm Theory Section

**Goal:** Add comprehensive kubeadm content to part1-theory covering cluster lifecycle and troubleshooting
**Depends on:** Phase 6
**Plans:** 1 plan

Plans:
- [x] 07-01: kubeadm operations theory (init, join, tokens, reset, config)

**Details:**
- Cluster creation with kubeadm (init, join, token management)
- Certificate management (view, renew, troubleshoot expiry)
- Node health troubleshooting (kubelet, static pods, control plane components)
- Upgrade procedures
- Backup and restore considerations

---

## Overview

Build a comprehensive Kubernetes interview preparation program: theory refresh content covering all CKA domains plus 15 realistic hands-on troubleshooting scenarios.

## Completed Phases

<details>
<summary>v1.0 MVP (Phases 1-4) - SHIPPED 2026-01-12</summary>

- [x] Phase 1: Foundation (3/3 plans) - Project structure, kind environment, lab framework
- [x] Phase 2: CKA Theory Refresh (6/6 plans) - Written content for all 6 CKA domains
- [x] Phase 3: Support Case Labs (5/5 plans) - 15 hands-on troubleshooting scenarios
- [x] Phase 4: Polish & Validation (2/2 plans) - Testing all labs, final documentation

</details>

## Progress

| Phase | Milestone | Plans Complete | Status | Completed |
|-------|-----------|----------------|--------|-----------|
| 1. Foundation | v1.0 | 3/3 | Complete | 2026-01-12 |
| 2. CKA Theory Refresh | v1.0 | 6/6 | Complete | 2026-01-12 |
| 3. Support Case Labs | v1.0 | 5/5 | Complete | 2026-01-12 |
| 4. Polish & Validation | v1.0 | 2/2 | Complete | 2026-01-12 |
| 5. Advanced Infrastructure Labs | v1.1 | 2/2 | Complete | 2026-01-14 |
| 6. Validate Labs on KIND | v1.1 | 1/1 | Complete | 2026-01-14 |
| 7. Kubeadm Theory Section | v1.1 | 1/1 | Complete | 2026-01-14 |

**v1.0:** 4 phases, 16 plans, 100% complete
**v1.1:** 3 phases, 4 plans, 100% complete
