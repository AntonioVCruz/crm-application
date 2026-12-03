# OroCRM browser E2E environment

The optional manual GitHub Actions workflow and its configuration, local
validation and source-build profiles are documented in
[Phase 5](PHASE5.md). Hosted smoke passed on the explicitly approved patched
fixture; strict-source dependency resolution remains blocked.

The initial browser smoke covers authentication, the empty Contacts list and
logout. Five consecutive clean cloud runs were verified against the pinned
local fixture; exact image, certificate and harness hashes are recorded in the
private project evidence. Phase 4 browser development and its current limits
are recorded in the linked coverage design.

Phase 4 adds [ten primary cases and four active guide flows](PHASE4.md), with
separate labels and documented native-test overlap. Future reliability work
targets **three consecutive clean full-scope runs**, per the user's 2026-12-02
decision. This does not alter the historical five-run Phase 3 evidence.

Run the Bash installer on Linux, Git Bash, or WSL with Docker Compose and curl available. WSL requires Docker Desktop integration to be enabled; this workstation uses Git Bash:

```bash
export ORO_E2E_STATE_DIR=/absolute/private/path/outside/the/checkout
bash tests/E2E/scripts/install-orocrm.sh up
```

The installer builds the current Git revision using Oro's pinned public PHP 8.5 / Node 24 builder and init images. It copies the local environment harness separately so uncommitted application changes are excluded. Resolved Composer and pnpm locks are retained in the private state directory and reused. Builds retain timestamped contexts and logs. The application image records the source revision; image IDs and the database digest are saved privately.

For an independently reviewed application fix, set `ORO_E2E_SOURCE_PATCH` to a private patch file. The installer checks and applies it only to its archived source copy, retains the patch, and includes its hash in the image tag. Report this source as patched; it is not verification of the unmodified revision.

Composer policy blocks the initial 7.1 source resolution on eight Twig advisories. An explicit `ORO_E2E_ALLOW_LOCAL_TWIG_ADVISORIES=1` permits only those advisory IDs during this local build and keeps them in the retained JSON audit. Leave it unset unless this exception has been accepted for the isolated test environment. This does not resolve the vulnerabilities or establish production suitability.

The dedicated Compose project is `orocrm-e2e-local`, with HTTP bound to `127.0.0.1:8099`. PostgreSQL has no published host port. No existing project services are reused. This local PHP development server is for isolated testing; deployment and production use require Oro's normal web server configuration.

Credentials are generated once in the private `secrets.env` and passed through a private runtime environment file. Never commit either file, print them in logs, or pass secrets as process arguments. Repeated installation preserves credentials and database records. An initialized database skips `oro:install`; restart preserves the named data volumes. SMTP is disabled, and websocket, external integration and scheduled-job behavior is outside this environment's initial scope.

Use `validate` to check the Compose configuration without starting services. Use `status`, `logs`, `restart`, or `stop` for lifecycle operations. `reset --confirm-local-reset` removes only this Compose project's containers and named volumes, then reinstalls. It clears application records, uploads, cache, sessions and application logs. It preserves private credentials, resolved dependency locks, build evidence and Docker images. Reset never changes another Compose project.

HTTP readiness is an infrastructure check. Rendering, authentication and cloud connectivity need separate verification. Source/environment revisions and actual validation evidence are recorded in the private project artifacts.

## Browser smoke

TC-01 signs in, navigates to Customers > Contacts, checks the destination's
"There are no contacts" state and enabled Create Contact button, then signs out
and checks the login form. It assumes a fresh fixture with no contacts. It does
not create business data; contact lifecycle coverage belongs in a separate case.

Supply the suite token only through `TESTRIGOR_API_KEY`. Configure
`orocrmPassword` as protected/hidden Test Data in the dedicated suite; enter it
only into the password-masked input. The committed variables contain only the
synthetic username and display name. Public suites expose test results: use
only synthetic fixture data, and review exports before archiving them. An
authorized owner export can contain a protected value in readable form.

The verified cloud route is HTTPS through a loopback proxy, forwarding to the
same HTTP fixture. Direct HTTP through the tunnel returned 502 during setup.
This follows the transport pattern in the
[Medusa E2E reference](https://github.com/AntonioVCruz/medusa/pull/1).

Generate a short-lived certificate outside the checkout with a localhost DNS
SAN, keep its private key outside served content, then start:

```bash
python tests/E2E/scripts/local-https.py \
  --cert "$ORO_E2E_STATE_DIR/tls/localhost-cert.pem" \
  --key "$ORO_E2E_STATE_DIR/tls/localhost-key.pem" \
  --port 18449 --upstream-port 8099
```

The proxy binds only to `127.0.0.1`. Verify the exact
`https://localhost:18449/user/login` URL and assets using that certificate as an
explicit trust anchor. For Node helpers, set `NODE_EXTRA_CA_CERTS` to the
certificate path. Do not disable TLS validation globally. The recorded browser
proof covers the designated Chrome desktop suite, not every browser/device.
Certificate replacement changes the verified environment.

Validate the local cases with all shared rules before running:

```bash
testrigor test-suite validate-syntax "$TESTRIGOR_SUITE_ID" \
  --test-cases-path 'tests/E2E/test-cases/*.yaml' \
  --rules-path 'tests/E2E/rules/*.yaml' --explicit-mutations

testrigor test-suite run "$TESTRIGOR_SUITE_ID" \
  --localhost --url 'https://localhost:18449/user/login' \
  --test-cases-path 'tests/E2E/test-cases/*.yaml' \
  --rules-path 'tests/E2E/rules/*.yaml' \
  --variables-path tests/E2E/variables.json \
  --settings-path tests/E2E/settings.yaml --labels orocrm-smoke \
  --junit-report-save-path "$PRIVATE_RUN_DIRECTORY/junit.xml"
```

The validation flag selects only the supplied rules; the run omits it and does
not replace saved suite cases/rules. Create a unique private report directory
first, keep execution synchronous, and serialize callers on the same suite.
The exported settings contain read-only fields, so submit only the versioned
overrides and compare saved settings after first use. The retry key's spelling
matches the backend. The verified run configuration disables case retries and
parallel execution; stored settings remained unchanged in the observed run.

Any change to a case, rule, variable, setting, app revision or environment, or
any failure, restarts the three-clean-run count for future verification scopes.
Local HTTP probes and syntax
validation do not count as browser passes.

## Phase 4 selection

Primary cases live in `test-cases/` with label `orocrm-phase4`. The four
additional teaching flows live in `guide-cases/` with label `orocrm-guide`.
They are independent and intentionally overlap some native Behat coverage.
Their current evidence status is recorded in [the design](PHASE4.md).

To select all 14 active cases after validation and within an approved execution scope, use
the same run options above with:

```bash
--test-cases-path 'tests/E2E/{test-cases,guide-cases}/*.yaml' \
--labels orocrm-all
```

For guide-only runs, use `tests/E2E/guide-cases/*.yaml` and `orocrm-guide`.
For primary-only runs, use `tests/E2E/test-cases/*.yaml` and `orocrm-phase4`.
All modes supply `tests/E2E/rules/*.yaml`, the same non-secret variables and
settings, and a unique private report path. Individual labels `tc-01` through
`tc-10` and `gf-01` through `gf-04` support debugging. GF-05 is a blocked
regression under `blocked-cases/`; the active globs exclude it. An individual pass cannot
complete a group's streak. Three unchanged combined runs, each containing all
14 cases with no failures or skips, can establish both groups' streaks together.
