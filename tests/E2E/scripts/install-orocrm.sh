#!/usr/bin/env bash
set -euo pipefail
umask 077

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repo=$(git -C "$script_dir" rev-parse --show-toplevel)
e2e="$repo/tests/E2E"
: "${ORO_E2E_STATE_DIR:?Set ORO_E2E_STATE_DIR to a private directory outside the checkout}"
mkdir -p "$ORO_E2E_STATE_DIR"
state=$(cd "$ORO_E2E_STATE_DIR" && pwd -P)
case "$state/" in "$repo/"*) echo 'State must be outside the checkout.' >&2; exit 1;; esac
export ORO_E2E_ENV_FILE="$state/runtime.env"
if command -v cygpath > /dev/null 2>&1; then
    export ORO_E2E_ENV_FILE
    ORO_E2E_ENV_FILE=$(cygpath -m "$ORO_E2E_ENV_FILE")
fi
action=${1:-up}
if [[ -n ${ORO_E2E_SOURCE_REVISION:-} && ! $ORO_E2E_SOURCE_REVISION =~ ^[0-9a-f]{40}$ ]]; then
    echo 'Application source must be a full commit SHA.' >&2
    exit 2
fi
sha=$(git -C "$repo" rev-parse --verify "${ORO_E2E_SOURCE_REVISION:-HEAD}^{commit}")
if [[ -f "$state/source-sha.txt" && $(cat "$state/source-sha.txt") != "$sha" ]]; then
    echo 'Use a separate private state directory for a different application source.' >&2
    exit 2
fi
harness=$(cd "$e2e/docker" && sha256sum * | sha256sum | cut -c1-12)
patch_hash=none
if [[ -n ${ORO_E2E_SOURCE_PATCH:-} ]]; then
    patch_hash=$(sha256sum "$ORO_E2E_SOURCE_PATCH" | cut -c1-12)
fi
export ORO_E2E_IMAGE="orocrm-e2e-source:${sha:0:12}-$harness-$patch_hash"
export ORO_E2E_PORT=${ORO_E2E_PORT:-8099}
export ORO_E2E_ALLOW_LOCAL_TWIG_ADVISORIES=${ORO_E2E_ALLOW_LOCAL_TWIG_ADVISORIES:-0}
ORO_E2E_IMAGE="${ORO_E2E_IMAGE}-twig${ORO_E2E_ALLOW_LOCAL_TWIG_ADVISORIES}"
export ORO_E2E_REFRESH_RELEASE_SYMFONY=${ORO_E2E_REFRESH_RELEASE_SYMFONY:-0}
case "$ORO_E2E_REFRESH_RELEASE_SYMFONY" in 0|1) ;; *) echo 'Invalid dependency refresh flag.' >&2; exit 2;; esac
ORO_E2E_IMAGE="${ORO_E2E_IMAGE}-symfony${ORO_E2E_REFRESH_RELEASE_SYMFONY}"
export ORO_E2E_DB_IMAGE

random_secret() { od -An -N24 -tx1 /dev/urandom | tr -d ' \n'; }
if [[ ! -f "$state/secrets.env" ]]; then
    printf 'ORO_E2E_DB_PASSWORD=%s\nORO_USER_PASSWORD=%s\nORO_SECRET=%s\n' \
        "$(random_secret)" "$(random_secret)" "$(random_secret)" > "$state/secrets.env"
fi
set -a
# shellcheck disable=SC1091
source "$state/secrets.env"
set +a
if [[ -f "$state/database-image.txt" ]]; then
    ORO_E2E_DB_IMAGE=$(cat "$state/database-image.txt")
else
    ORO_E2E_DB_IMAGE=postgres:18.6
fi
cat > "$ORO_E2E_ENV_FILE" <<EOF
ORO_ENV=prod
ORO_SECRET=$ORO_SECRET
ORO_DB_URL=postgresql://oro_e2e:$ORO_E2E_DB_PASSWORD@db:5432/oro_e2e?sslmode=disable&charset=utf8&serverVersion=18
ORO_DB_DSN=postgresql://oro_e2e:$ORO_E2E_DB_PASSWORD@db:5432/oro_e2e?sslmode=disable&charset=utf8&serverVersion=18
ORO_MQ_DSN=dbal:
ORO_SEARCH_ENGINE_DSN=orm:?prefix=oro_search
ORO_SESSION_DSN=native:
ORO_MAILER_DSN=null://null
ORO_USER_NAME=e2e_admin
ORO_USER_PASSWORD=$ORO_USER_PASSWORD
ORO_USER_FIRSTNAME=E2E
ORO_USER_LASTNAME=Administrator
ORO_USER_EMAIL=e2e-admin@example.test
ORO_ORGANIZATION_NAME=E2E
ORO_LANGUAGE=en
ORO_FORMATTING_CODE=en_US
ORO_SAMPLE_DATA=n
ORO_APP_URL=http://127.0.0.1:$ORO_E2E_PORT
ORO_WEBSOCKET_SERVER_DSN=
ORO_WEBSOCKET_FRONTEND_DSN=
ORO_WEBSOCKET_BACKEND_DSN=
EOF
dc() { docker compose -p orocrm-e2e-local -f "$e2e/docker/compose.yaml" "$@"; }
redact() {
    local line
    while IFS= read -r line || [[ -n "$line" ]]; do
        line=${line//"$ORO_USER_PASSWORD"/[REDACTED]}
        line=${line//"$ORO_E2E_DB_PASSWORD"/[REDACTED]}
        line=${line//"$ORO_SECRET"/[REDACTED]}
        printf '%s\n' "$line"
    done
}
wait_http() {
    local deadline=$((SECONDS + 180))
    until curl --fail --silent --location "http://127.0.0.1:$ORO_E2E_PORT/user/login" > /dev/null; do
        if (( SECONDS >= deadline )); then dc logs --tail=60 app; return 1; fi
        sleep 2
    done
    echo "HTTP ready: http://127.0.0.1:$ORO_E2E_PORT/user/login"
}
build() {
    local stamp context
    stamp=$(date -u +%Y%m%dT%H%M%SZ)
    context="$state/builds/$stamp"
    mkdir -p "$context/application" "$state/locks"
    # Windows autocrlf must not rewrite Linux shebangs in the source archive.
    git -c core.autocrlf=false -C "$repo" archive "$sha" | tar -x -C "$context/application"
    if [[ -n ${ORO_E2E_SOURCE_PATCH:-} ]]; then
        git -C "$context/application" apply --check "$ORO_E2E_SOURCE_PATCH"
        git -C "$context/application" apply "$ORO_E2E_SOURCE_PATCH"
        cp "$ORO_E2E_SOURCE_PATCH" "$state/builds/$stamp-source.patch"
    fi
    cp -R "$e2e/docker" "$context/e2e"
    [[ ! -f "$state/locks/composer.lock" ]] || cp "$state/locks/composer.lock" "$context/application/"
    [[ ! -f "$state/locks/pnpm-lock.yaml" ]] || cp "$state/locks/pnpm-lock.yaml" "$context/application/"
    docker build --progress=plain --build-arg "SOURCE_SHA=$sha" -t "$ORO_E2E_IMAGE" \
        --build-arg "ALLOW_LOCAL_TWIG_ADVISORIES=$ORO_E2E_ALLOW_LOCAL_TWIG_ADVISORIES" \
        --build-arg "REFRESH_RELEASE_SYMFONY=$ORO_E2E_REFRESH_RELEASE_SYMFONY" \
        -f "$e2e/docker/Dockerfile" "$context" 2>&1 | tee "$state/builds/$stamp.log"
    local container
    container=$(docker create "$ORO_E2E_IMAGE")
    docker cp "$container:/var/www/oro/composer.lock" "$state/locks/composer.lock"
    docker cp "$container:/var/www/oro/pnpm-lock.yaml" "$state/locks/pnpm-lock.yaml"
    docker cp "$container:/var/www/oro/e2e-composer-audit.json" "$state/builds/$stamp-audit.json"
    if [[ $ORO_E2E_REFRESH_RELEASE_SYMFONY == 1 ]]; then
        docker cp "$container:/var/www/oro/e2e-composer-lock-before.sha256" "$state/locks/original-composer-lock.sha256"
    fi
    docker rm "$container" > /dev/null
    docker image inspect "$ORO_E2E_IMAGE" --format '{{.Id}}' > "$state/application-image.txt"
    printf '%s\n' "$sha" > "$state/source-sha.txt"
}
case "$action" in
    build) build ;;
    up)
        docker image inspect "$ORO_E2E_IMAGE" > /dev/null 2>&1 || build
        docker image inspect "$ORO_E2E_DB_IMAGE" > /dev/null 2>&1 || docker pull "$ORO_E2E_DB_IMAGE"
        docker image inspect "$ORO_E2E_DB_IMAGE" --format '{{index .RepoDigests 0}}' > "$state/database-image.txt"
        ORO_E2E_DB_IMAGE=$(cat "$state/database-image.txt")
        export ORO_E2E_DB_IMAGE
        dc up -d --wait db
        # Installation status is determined from the database, not a host marker.
        if [[ $(dc exec -T db psql -U oro_e2e -d oro_e2e -Atc "SELECT to_regclass('e2e_harness.installation') IS NOT NULL") != t ]]; then
            if [[ $(dc exec -T db psql -U oro_e2e -d oro_e2e -Atc "SELECT count(*) FROM pg_tables WHERE schemaname='public'") != 0 ]]; then
                echo 'Partial or unknown installation detected; inspect it before an explicit local reset.' >&2
                exit 1
            fi
            dc run --rm install 2>&1 | redact | tee "$state/install-$(date -u +%Y%m%dT%H%M%SZ).log"
            dc exec -T db psql -v ON_ERROR_STOP=1 -U oro_e2e -d oro_e2e -c \
                "CREATE SCHEMA e2e_harness; CREATE TABLE e2e_harness.installation (source_sha text NOT NULL); INSERT INTO e2e_harness.installation VALUES ('$sha');"
        elif [[ $(dc exec -T db psql -U oro_e2e -d oro_e2e -Atc 'SELECT source_sha FROM e2e_harness.installation') != "$sha" ]]; then
            echo 'Database belongs to a different source revision; use an isolated state/project or explicitly reset.' >&2
            exit 1
        fi
        dc up -d app consumer
        wait_http
        ;;
    status) dc ps; dc exec -T db pg_isready -U oro_e2e -d oro_e2e; wait_http ;;
    validate) dc config --quiet ;;
    logs) dc logs --tail=100 app consumer 2>&1 | redact ;;
    restart) dc restart db app consumer; wait_http ;;
    stop) dc stop ;;
    reset)
        [[ ${2:-} == --confirm-local-reset ]] || { echo 'Pass --confirm-local-reset to remove only orocrm-e2e-local volumes; private credentials and build locks survive.' >&2; exit 2; }
        dc down --volumes
        bash "$0" up
        ;;
    *) echo 'Usage: install-orocrm.sh {build|up|status|logs|restart|stop|reset --confirm-local-reset}' >&2; exit 2 ;;
esac
