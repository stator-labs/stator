---
title: Runbook standard and lab best practices
updated: 2026-12-08
---

# Runbook standard and lab best practices

This guide defines the operational runbook standard for Project Stator (aligned with `career-os` `docs/runbooks/STANDARD.md`) and grounds Lab 00 and Labs 01 to 11 in current AWS landing-zone and OpenTofu best practices.

## 1. Runbook standard (9 required sections)

Every lab `## Operations` section (or dedicated `RUNBOOK.md` for complex labs) must state:

1. **Metadata:** `Owner`, `Service / Scope`, `Automation Level` (`Manual`, `Semi-automated`, `Automated`), `Last Drilled` (`YYYY-MM-DD` or `Never`), and `Drill Status` (`VERIFIED`, `PARTIAL`, or `UNVERIFIED`).
2. **Purpose:** What operational task or failure mode this handles, and what is out of scope.
3. **Trigger:** Alert, HTTP status, schedule, or manual command that invokes the runbook.
4. **Preconditions & Access:** Required host, directory, CLI tools, SSO profile or OIDC role, and safety checks.
5. **Steps:** Copy-pasteable commands with expected output. Tag unexecuted steps `[UNVERIFIED]`.
6. **Verification:** Concrete health, drift, or tag checks proving success.
7. **Rollback / Abort Path:** Exact revert or detach commands if a step fails.
8. **Escalation:** Who to notify and when to open a postmortem (`What broke`).
9. **Drill Log:** Dated, sanitized real command output. Never fabricate output.

## 2. AWS landing-zone and OpenTofu lab best practices

- **Execution over explanation:** Runbooks are optimized for rapid execution under stress, separate from architecture docs (Rootly [6], PagerDuty [4]).
- **Continuous game-day drills:** Stage controlled failures (such as the `$30` kill-switch SCP) using real tools and log gaps in `What broke` (Google SRE Workbook Ch. 9 [1], Ch. 10 [2]).
- **Operations as versioned code:** Keep OpenTofu, SCPs, and runbooks in Git and test them automatically (AWS Well-Architected Operational Excellence [8]).
- **Multi-account blast-radius isolation:** Separate `Management` (org, SCPs, budgets, CloudTrail) from `Labs` (ephemeral workloads) using deny-list SCPs and short-lived IAM Identity Center SSO or OIDC (AWS Organizations SCPs [14], AWS Security Reference Architecture [15]).
- **Mocked `tofu test` suites per stack:** Validate SCP JSON, tag policies, IMDSv2 defaults, and variable validation offline in CI with `mock_provider` before any AWS apply (OpenTofu Testing [16]).
- **Isolated ephemeral stacks:** One folder per lab (`labs/NN-*/infra/`), distinct S3 state keys with native `use_lockfile = true`, mandatory cost tags (`project`, `lab`, `stack`, `ephemeral`), and one-command teardown (`make down` / `make nuke`).

## 3. Sources

Sources [1] to [13] come from `career-os` `docs/runbooks/RESEARCH.md`. Sources [14] to [16] were NOT fetched in this run (no web search or extract provider was configured), so treat them as unverified leads until someone reads them.

- [1] Google SRE Workbook: Incident Response (Ch. 9): https://sre.google/workbook/incident-response
- [2] Google SRE Workbook: Postmortem Culture (Ch. 10): https://sre.google/workbook/postmortem-culture
- [4] PagerDuty: What is a Runbook?: https://www.pagerduty.com/resources/automation/learn/what-is-a-runbook
- [6] Rootly: What Is a Runbook?: https://docs.rootly.com/glossary/runbook
- [8] AWS Well-Architected: Operational Excellence: https://docs.aws.amazon.com/wellarchitected/latest/framework/operational-excellence.html
- [14] AWS Organizations: Service Control Policies: https://docs.aws.amazon.com/organizations/latest/userguide/orgs_manage_policies_scps.html
- [15] AWS Security Reference Architecture (SRA): https://docs.aws.amazon.com/prescriptive-guidance/latest/security-reference-architecture/architecture.html
- [16] OpenTofu CLI: `tofu test` and mocking: https://opentofu.org/docs/cli/commands/test/
