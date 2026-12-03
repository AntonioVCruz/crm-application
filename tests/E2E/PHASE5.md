# Optional GitHub Actions browser checks

Hosted result (2026-12-03): **smoke passed on GitHub Actions** in
[run 47157155550](https://github.com/AntonioVCruz/crm-application/actions/runs/47157155550) at source/harness
`71d683487fbbec6c887075e10a9fae4c581f2c5e` plus the explicitly approved fixture patch.
JUnit: **1 case, 0 failures, 0 skips**; CLI exit 0; trusted localhost HTTPS;
final fixture clean with both default groups preserved. The downloadable
artifact includes the Composer audit with 8 known Twig findings.
The vulnerabilities were not fixed. Saved suite content/settings are unchanged.
This verifies the smoke route only, not all 14 hosted cases or a reliability streak.

Two of three approved fixture attempts were used. The first fixture attempt
[47154122893](https://github.com/AntonioVCruz/crm-application/actions/runs/47154122893)
also passed; the final revision adds audit artifact retention. The strict
source attempt [47152791447](https://github.com/AntonioVCruz/crm-application/actions/runs/47152791447)
failed on the known advisory blocker. Strict remains the dispatch default.
GF-05 remains excluded. Earlier preparation notes below are historical.

Hosted update (2026-12-03): the workflow was installed on the user's fork and
[run 47152791447](https://github.com/AntonioVCruz/crm-application/actions/runs/47152791447)
failed during Composer dependency resolution under the strict advisory policy.
Gate, checkout, CLI installation, private fixture preparation, artifact upload
and cleanup passed; browser execution was skipped. Hosted browser connectivity
remains unverified. The two secrets and two variables are configured on the fork.

The pending optional `fixture_profile=phase4-fixture` applies the two-line
compatibility patch only to the archived build source and permits only the
eight known Twig advisory IDs. Audit findings stay visible, and any additional
advisory still fails the build. Strict mode remains the default. Using this
profile on GitHub requires explicit hosted-fixture approval: the user approved
up to three hosted smoke attempts on 2026-12-03. This is not an upstream security fix.
The original local-phase record follows for historical context.

The workflow at `.github/workflows/e2e-tests.yml` is prepared for review and
validated locally. **Hosted execution is unverified.** No workflow was pushed,
repository secret or variable changed, or new cloud browser run started during
Phase 5. The three clean Phase 4 runs remain evidence for their exact local
fixture, not for this CI environment. GF-05 stays excluded; investigation is
deferred until after Phase 5.

## Decisions for this repository

| Decision | Behavior and reason |
| --- | --- |
| Trigger | Manual dispatch from the trusted default branch only. No application workflow conventions were found in the baseline review, and a source build plus browser service should remain opt-in. No push, PR or schedule trigger. |
| Scope | One read-only smoke case by default; an operator can select all ten primary cases plus four guides. GF-05 is outside both selections. |
| Gate | `ORO_E2E_ENABLED=true`, suite ID, token and matching application password are required. Missing configuration cleanly skips the browser job. The gate checks no repository code out. |
| Authority | `contents: read`; checkout does not persist credentials. No `pull_request_target`, fork PR execution or non-default-branch dispatch with service secrets. |
| Deployment | Build the checked-out application with the existing source installer and digest-pinned Oro toolchain. PostgreSQL is pinned to the Phase 2 digest. State is private and outside the checkout. Mail is disabled; no sample data. |
| Browser route | A loopback HTTPS proxy forwards to the local app; the CLI's `--localhost` tunnel exposes that route to the designated cloud browser. Certificate validation stays enabled through an explicit localhost certificate. This route passed Phase 4 locally; GitHub-hosted networking is still unverified. |
| Failure semantics | Advisory: it is not configured as a required branch check. The browser job still fails on a nonzero CLI status, missing/wrong JUnit scope, any failure/skip or failed cleanup. No `continue-on-error` hides those results. |
| Duration | 100-minute job ceiling, including a 55-minute source build and 40-minute execution step. Phase 4 full browser runs took roughly 24-26 minutes. Hosted build time, memory and disk requirements are unverified. |
| Serialization | One stable suite-specific GitHub concurrency group, with no cancellation of active runs. Local runs and other repositories must be coordinated by the operator; GitHub concurrency is repository-scoped. An idle check before execution stops if it sees an existing run, but does not provide an atomic distributed lock. |
| Remote state | Run-supplied files and settings; no execution-time `--explicit-mutations`, no saved-suite replacement. Validation uses that flag only to select local rules for parsing. Retries remain zero and cases sequential. |
| Evidence | Unique artifact name per GitHub run/attempt; JUnit, sanitized CLI output, source/harness hashes, dependency-lock hashes, image identity, trusted HTTPS probe and final record counts. Only an explicit file allowlist is uploaded, after successful sanitation. Seven-day retention. |
| Cleanup | The proxy is stopped on runner exit. An always-run step stops only `orocrm-e2e-local`; there is no database reset or bulk record deletion. Hosted runner disposal removes ephemeral state. On interruption, inspect the cloud run before another dispatch. |

## Build prerequisite at the current source revision

The Phase 4 fixture uses source `f32a37e5e643243eba05c6831bbbdd5dd9124a51`
with a separate two-line Composer compatibility patch and an explicitly accepted
local exception for eight Twig advisories. An unmodified build of that revision
was blocked during Phase 2. Those prerequisites have not been resolved by the
CI integration.

The workflow **does not apply the private patch or enable the advisory bypass**.
Before hosted execution, separately review and resolve the dependency constraints
and advisory policy in the source being tested. A successful local patched build
does not demonstrate that this workflow can build unmodified source. The workflow
keeps the build failure visible until that prerequisite is resolved. No GF-05 fix
is part of this work.

The distribution does not commit its resolved Composer/pnpm locks. The installer
retains them within the private state directory, and the report records their
hashes. A fresh hosted build can resolve different dependencies; digest-pinned
toolchain images alone do not freeze the application dependency graph. Agree on
versioned locks or an approved retained-lock source before claiming repeatable
hosted builds.

## Configuration and operation

Configure these only after approval to enable the workflow:

| Kind | Name | Purpose |
| --- | --- | --- |
| Repository variable | `ORO_E2E_ENABLED` | Literal `true` enables the gate; absent/false skips it. |
| Repository variable | `TESTRIGOR_SUITE_ID` | Dedicated Chrome desktop CI suite. |
| Repository secret | `TESTRIGOR_CI_TOKEN` | A credential authorized to execute that suite; mapped to `TESTRIGOR_API_KEY` only where needed. |
| Repository secret | `ORO_E2E_ADMIN_PASSWORD` | Must match the suite's existing protected `orocrmPassword`. Use 20-128 URL-safe letters, digits, underscores or hyphens. It initializes the ephemeral application fixture. |

The suite needs the synthetic username/display name from `variables.json` and a
protected `orocrmPassword`. Do not put that password into the file or an ordinary
run variable. Account/display name and the explicit Remember me prerequisite
match the Phase 4 flows. Keep results synthetic if the selected suite is public.

For the fork simulation the proposed owner is the fork operator, who controls
the suite and GitHub secrets and triages failures. A separate CI suite is
preferred for hosted work so local development cannot cancel it. Its creation,
protected variable setup and first execution require explicit approval; this
phase did not perform them. Upstream suite ownership, service budget, token
holder and removal responsibility remain maintainer decisions, not commitments
on their behalf.

To rotate credentials, pause dispatches, wait for the suite to become idle,
replace the GitHub token, and revoke the old token. To rotate the application
password, update the protected suite value and matching GitHub secret together
before the next ephemeral install. Never overlap local and hosted callers.

To remove the integration, disable `ORO_E2E_ENABLED`, wait for any active cloud
run to finish, then revoke/remove its token and configuration and delete the
workflow. Disabling a gate does not cancel an already-active cloud run.

After resolving the build prerequisite and obtaining hosted-run approval,
dispatch `smoke` first. Inspect the GitHub exit status, JUnit, cloud run URL,
HTTPS probe and record counts. A missing report, skipped job, timeout or
infrastructure failure is not a browser pass. A hard timeout or cancellation
can prevent final artifact upload; inspect remote run state before retrying.
Run `full` only within an approved scope. CI reliability needs its own three
consecutive clean full-scope runs; Phase 4's local streak cannot certify it.

## Local validation

Actionlint 1.7.12 and Git Bash syntax checks passed. The Python helper compiles.
Thirty-four local behavioral checks passed: gate configuration and trust cases,
fixture preparation, credential redaction, idle-suite checks, exact JUnit scope,
failure/skip/missing-report/leftover rejection and shell pipeline exit handling.
The CLI, network and Docker calls in failure-path simulations were stubbed; these
checks do not count as hosted or browser execution. Details and file hashes are
retained in the private Phase 5 evidence.

Action pins were resolved through the GitHub API on 2026-12-03: checkout
v7.0.1, setup-node v7.2.0 and upload-artifact v7.0.2. CLI version is exactly 3.0.0,
matching the locally verified installation. Sources:
[GitHub concurrency](https://docs.github.com/en/actions/how-tos/write-workflows/choose-when-workflows-run/control-workflow-concurrency),
[checkout](https://github.com/actions/checkout),
[setup-node](https://github.com/actions/setup-node), and
[upload-artifact](https://github.com/actions/upload-artifact).

Phase 6 is the already-selected upstream-style contribution simulation on
`AntonioVCruz/crm-application`, following contribution guidelines and good
practices. Publication remains a separate approval step.
