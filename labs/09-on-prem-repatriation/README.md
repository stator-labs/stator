---
lab: "09"
title: "On-Premises Repatriation"
status: idea
effort: "2–3 weekends"
cost_estimate: "~$0"
cost_spent: 0
roles: [Platform, SA, Defense]
---

# Lab 09 · On-Premises Repatriation

**Proof:** _not yet_

## Scenario
The steady-state catalog API may cost more in the cloud than on rented bare metal or colo hardware. Platform needs real deployment numbers and a migration plan before committing to repatriation.

## Requirements
- **Functional:** run Stator on local k3s/Talos with a KubeVirt VM workload, CloudNativePG, a cloud-vs-colo TCO memo and a data migration plan with RPO and RTO.
- **SLO / reliability:** stated RPO/RTO bounds for Postgres migration cutover with verified service health.
- **Cost ceiling:** `~$0` AWS spend (local cluster evaluation).
- **Security & compliance:** local network isolation, declarative cluster manifests and reproducible image digests.

## What I built
_Planned:_
- Stator on local k3s/Talos
- KubeVirt VM workload + CloudNativePG
- Cloud-vs-colo TCO memo for the steady-state API

## Cost receipt
| Spent | Idle | Teardown |
|---|---|---|
| — | — | — |

## Operations
- **Prerequisites:** Lab 00 (Account Foundation), Lab 03 (Ephemeral EKS Clusters).
- **Last drilled:** `Never` (`UNVERIFIED`)
- **Purpose:** deploy Stator locally on k3s/Talos with KubeVirt and CloudNativePG, and benchmark cloud-vs-colo TCO.
- **Steps:** boot local k3s/Talos cluster, apply KubeVirt + CloudNativePG manifests, run RPO/RTO cutover drill, then destroy local cluster (planned).
- **Verification:** `catalog-api` passes health checks against CloudNativePG within stated RPO/RTO.
- **Rollback:** abort cutover and keep traffic on existing endpoint; destroy local VMs.
- **Teardown:** `k3d cluster delete` / local VM teardown (`$0` AWS spend).

## Decisions
_None yet._

## What broke
_Nothing yet._

## What I'd change
_TBD._

**Target roles:** Platform, SA, Defense
