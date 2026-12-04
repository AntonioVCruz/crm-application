# Optional browser E2E coverage

These tests exercise the assembled OroCRM deployment through testRigor: login,
contact validation and persistence, account relationships, filtering, task
workflow and call duration. Ten primary cases and four teaching flows use
shared rules and synthetic records. See [coverage](PHASE4.md) for the outcome
mapping and native Behat overlap. A passing save notification alone is not
enough: write cases leave the record, reopen it and check saved values.

## Local environment

The installer builds a Git archive of the application source using digest-pinned
Oro images, starts a private PostgreSQL database and installs one synthetic
administrator without demo data. Outbound email is disabled. This fixture uses
PHP's development server; external integrations and production web-server
behavior are outside this coverage.

```bash
export ORO_E2E_STATE_DIR=/absolute/private/path/outside/the/checkout
bash tests/E2E/scripts/install-orocrm.sh up
```

Use `status`, `logs`, `restart` or `stop` for the same isolated Compose project.
The installer preserves data on repeat execution. The explicit
`reset --confirm-local-reset` command deletes only that project's volumes;
it must not be used to hide failed test cleanup. Keep secrets, TLS keys,
dependency locks and build logs outside the checkout.

For browser execution, create a short-lived localhost certificate with DNS SAN
`localhost`, then start `scripts/local-https.py` with `--cert`, `--key`,
`--port 18449 --upstream-port 8099`. Trust that certificate explicitly through
`NODE_EXTRA_CA_CERTS`; do not disable TLS verification. The verified route is
HTTPS localhost through the CLI tunnel, forwarding to HTTP on port 8099.

## Test execution

Install `@testrigor/testrigor-cli@3.0.0`. Use `TESTRIGOR_API_KEY` for the suite
credential and `TESTRIGOR_SUITE_ID` for its ID. The suite's protected
`orocrmPassword` must match the fixture administrator password. Never put the
password in `variables.json`, shell arguments or ordinary test data. Serialize
every caller using that suite, including local and other-repository callers.

```bash
testrigor test-suite validate-syntax "$TESTRIGOR_SUITE_ID" \
  --test-cases-path 'tests/E2E/{test-cases,guide-cases}/*.yaml' \
  --rules-path 'tests/E2E/rules/*.yaml' --explicit-mutations

testrigor test-suite run "$TESTRIGOR_SUITE_ID" \
  --localhost --url 'https://localhost:18449/user/login' \
  --test-cases-path 'tests/E2E/{test-cases,guide-cases}/*.yaml' \
  --rules-path 'tests/E2E/rules/*.yaml' \
  --variables-path tests/E2E/variables.json \
  --settings-path tests/E2E/settings.yaml --labels orocrm-all \
  --junit-report-save-path /private/existing/report-directory/junit.xml
```

Validation's flag selects local rules for parsing. Ordinary execution omits
`--explicit-mutations` and does not replace saved-suite content. The settings
file disables retries and parallel execution. Check CLI exit status, exact
JUnit case count, failures/skips and final record counts. A syntax check or HTTP
probe is not a browser pass. A failed write may leave an owned record: preserve
its identity and clean only that record through the UI before further local
write runs. Never reset the database to manufacture a clean result.

## Manual GitHub Actions workflow

The workflow is opt-in, advisory and restricted to manual dispatch from the
trusted default branch. It does not run on PRs or schedules. Configure:

| Setting | Kind | Purpose |
| --- | --- | --- |
| `ORO_E2E_ENABLED=true` | Variable | Explicitly enable execution |
| `TESTRIGOR_SUITE_ID` | Variable | Dedicated Chrome desktop suite |
| `TESTRIGOR_CI_TOKEN` | Secret | Credential authorized for that suite |
| `ORO_E2E_ADMIN_PASSWORD` | Secret | Match protected `orocrmPassword`; 20-128 URL-safe letters, digits, underscores or hyphens |

Missing configuration skips the browser job cleanly. The gate checks out no
repository code. Actions are pinned by SHA, the CLI is pinned, and workflow
permissions are read-only. Checkout does not persist credentials. Concurrency
is suite-specific within this repository; an idle check detects existing runs
but cannot replace coordination with local callers or other repositories.

Dispatch `smoke` for TC-01 or `full` for all 14 cases. The application source can
be the checkout or one of the explicitly pinned upstream/release revisions.
Provenance records application and harness SHAs separately; update pins when
selecting a newer revision. The 100-minute job ceiling includes a 55-minute
build and a 40-minute browser step. Uploads retain JUnit, sanitized diagnostics,
audit, image identities, lock hashes and cleanup results for seven days.
Interruption can prevent upload; inspect the cloud run before another dispatch.

Strict dependency policy is the default. The baseline development source is
blocked by dependency constraints and Twig advisories. An optional fixture-only
companion commit enables the previously tested development compatibility patch
and an eight-ID advisory allowlist, retaining audit findings. That is a bounded
test exception, not a vulnerability fix or production deployment recommendation.
The release fixture uses no development compatibility patch. Unexpected
advisories still fail. Do not enable either exception without explicit approval.

Development source does not commit resolved dependency locks; release 7.0.4 does.
By default the installer preserves source locks. Each build retains private
locks and reports their hashes; fresh resolution may drift. Digest-pinned
toolchains alone do not freeze the application dependency graph. An explicit
release-only `security-refresh` option updates compatible Symfony dependencies
within declared constraints; it records original/new lock hashes and resolved
versions. It does not broaden the advisory allowlist or apply the development
compatibility patch. That result is a release-based deployment with updated
dependencies, not the original release dependency graph.

The fork operator owns the demonstration suite, credentials and failure triage.
An upstream suite, service plan, token holder, budget and rotation/removal
responsibility require maintainer agreement. Rotate token and matching password
secrets only while the suite is idle. To remove CI, disable `ORO_E2E_ENABLED`,
wait for active work to finish, revoke the token and remove the workflow/config.

## Service visibility and acceptance

This is an optional external browser service dependency. The demonstration uses
a public suite and fictitious data. Current public-plan terms describe public,
searchable test content, an Unlicense grant and possible publication of execution
videos. Maintainers must review the service terms and choose an appropriate
account/plan before adopting the integration. No cost, entitlement or upstream
acceptance guarantee is made. See [terms](https://testrigor.com/terms-of-use/),
[public-plan details](https://testrigor.com/sign-up?planid=free_public1) and
[parallelization limits](https://support.testrigor.com/support/solutions/articles/154000231507-how-to-execute-test-cases-in-parallel-in-testrigor-).
