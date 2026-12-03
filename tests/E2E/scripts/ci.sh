#!/usr/bin/env bash
set -euo pipefail
umask 077

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repo=$(git -C "$script_dir" rev-parse --show-toplevel)
cd "$repo"
: "${ORO_E2E_STATE_DIR:?Set an isolated private state directory}"
: "${E2E_REPORT_DIR:?Set an artifact report directory}"
support="$script_dir/ci-support.py"
installer="$script_dir/install-orocrm.sh"

case "${1:-}" in
    build)
        case "${E2E_DEPENDENCY_PROFILE:-source-lock}" in
            source-lock) export ORO_E2E_REFRESH_RELEASE_SYMFONY=0 ;;
            security-refresh) export ORO_E2E_REFRESH_RELEASE_SYMFONY=1 ;;
            *) echo 'Unsupported dependency profile.' >&2; exit 2 ;;
        esac
        case "${E2E_FIXTURE_PROFILE:-strict}" in
            strict) unset ORO_E2E_SOURCE_PATCH; export ORO_E2E_ALLOW_LOCAL_TWIG_ADVISORIES=0 ;;
            phase4-fixture)
                # Dispatching this profile needs explicit hosted-fixture approval.
                export ORO_E2E_SOURCE_PATCH="$repo/tests/E2E/docker/fixture-compatibility.patch"
                export ORO_E2E_ALLOW_LOCAL_TWIG_ADVISORIES=1
                ;;
            release-fixture)
                unset ORO_E2E_SOURCE_PATCH
                export ORO_E2E_ALLOW_LOCAL_TWIG_ADVISORIES=1
                ;;
            *) echo 'Unsupported fixture profile.' >&2; exit 2 ;;
        esac
        bash "$installer" up
        python3 "$support" provenance
        ;;
    run)
        : "${TESTRIGOR_API_KEY:?Set TESTRIGOR_API_KEY in the execution step}"
        : "${TESTRIGOR_SUITE_ID:?Set TESTRIGOR_SUITE_ID}"
        case "${E2E_SCOPE:-smoke}" in
            smoke) cases="$repo/tests/E2E/test-cases/*.yaml"; label=orocrm-smoke; expected=1 ;;
            tc10) cases="$repo/tests/E2E/test-cases/*.yaml"; label=tc-10; expected=1 ;;
            full) cases="$repo/tests/E2E/{test-cases,guide-cases}/*.yaml"; label=orocrm-all; expected=14 ;;
            *) echo 'Unsupported coverage scope.' >&2; exit 2 ;;
        esac
        # A local run or another repository can bypass GitHub's concurrency group.
        # This guard detects an existing run, but is not a distributed lock.
        python3 "$support" idle
        testrigor --version
        testrigor test-suite validate-syntax "$TESTRIGOR_SUITE_ID" \
            --test-cases-path "$cases" --rules-path "$repo/tests/E2E/rules/*.yaml" --explicit-mutations
        mkdir -p "$ORO_E2E_STATE_DIR/tls"
        openssl req -x509 -newkey rsa:2048 -sha256 -days 1 -nodes \
            -subj /CN=localhost -addext 'subjectAltName=DNS:localhost,IP:127.0.0.1' \
            -keyout "$ORO_E2E_STATE_DIR/tls/localhost-key.pem" \
            -out "$ORO_E2E_STATE_DIR/tls/localhost-cert.pem" > /dev/null 2>&1
        python3 "$script_dir/local-https.py" \
            --cert "$ORO_E2E_STATE_DIR/tls/localhost-cert.pem" \
            --key "$ORO_E2E_STATE_DIR/tls/localhost-key.pem" \
            --port 18449 --upstream-port 8099 --audit-api > "$ORO_E2E_STATE_DIR/proxy.log" 2>&1 &
        proxy_pid=$!
        trap 'kill "$proxy_pid" 2>/dev/null || true; wait "$proxy_pid" 2>/dev/null || true' EXIT
        export NODE_EXTRA_CA_CERTS="$ORO_E2E_STATE_DIR/tls/localhost-cert.pem"
        python3 "$support" probe
        python3 "$support" idle
        # Do not use --explicit-mutations for execution or supply tokens in argv.
        # The command stays synchronous; pipefail retains a CLI failure through tee.
        set +e
        testrigor test-suite run "$TESTRIGOR_SUITE_ID" --localhost \
            --url https://localhost:18449/user/login \
            --test-cases-path "$cases" --rules-path "$repo/tests/E2E/rules/*.yaml" \
            --variables-path "$repo/tests/E2E/variables.json" \
            --settings-path "$repo/tests/E2E/settings.yaml" --labels "$label" \
            --branch "${ORO_E2E_SOURCE_LABEL:-$E2E_BRANCH}" --commit "${ORO_E2E_SOURCE_REVISION:-$E2E_COMMIT}" \
            --junit-report-save-path "$E2E_REPORT_DIR/junit.xml" \
            2>&1 | python3 "$support" redact | tee "$E2E_REPORT_DIR/cli.log"
        pipeline=("${PIPESTATUS[@]}")
        set -e
        # Verify exact report scope and clean fixture even if the CLI returned zero.
        set +e
        python3 "$support" result "$expected" "${pipeline[0]}"
        result_code=$?
        set -e
        for code in "${pipeline[@]}"; do
            if (( code != 0 )); then exit "$code"; fi
        done
        exit "$result_code"
        ;;
    collect)
        python3 "$support" collect
        ;;
    stop)
        # Ephemeral hosted runners dispose of volumes; never reset a shared host.
        if [[ -f "$ORO_E2E_STATE_DIR/runtime.env" ]]; then bash "$installer" stop; fi
        ;;
    *) echo 'Usage: ci.sh {build|run|collect|stop}' >&2; exit 2 ;;
esac
