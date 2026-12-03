"""CI fixture setup, provenance and sanitized artifacts. Never export credentials."""

import hashlib
import json
import os
from pathlib import Path
import re
import secrets
import ssl
import subprocess
import sys
import time
import urllib.request
import xml.etree.ElementTree as ET

REPO = Path(__file__).resolve().parents[3]
STATE = Path(os.environ['ORO_E2E_STATE_DIR']).resolve()
REPORT = Path(os.environ['E2E_REPORT_DIR']).resolve()
DATABASE = 'postgres@sha256:e3d24f6906d0760bf4da0dae872415391ededefad23fd471c47dc53b0ddf3c42'
PROFILE = os.environ.get('E2E_FIXTURE_PROFILE', 'strict')
if PROFILE not in {'strict', 'phase4-fixture', 'release-fixture'}:
    raise SystemExit('Unsupported fixture profile.')
PATCH = REPO / 'tests/E2E/docker/fixture-compatibility.patch' if PROFILE == 'phase4-fixture' else None
DEPENDENCY_PROFILE = os.environ.get('E2E_DEPENDENCY_PROFILE', 'source-lock') or 'source-lock'
if DEPENDENCY_PROFILE not in {'source-lock', 'security-refresh'}:
    raise SystemExit('Unsupported dependency profile.')
SOURCES = {
    'upstream-master': ('f32a37e5e643243eba05c6831bbbdd5dd9124a51', 'master'),
    'release-7.0.4': ('a37584eabd25ab46fce869b7d2849f037b77a9ec', '7.0.4'),
}


def inside(path, parent):
    return path == parent or parent in path.parents


if inside(STATE, REPO) or inside(REPORT, REPO) or inside(REPORT, STATE) or inside(STATE, REPORT):
    raise SystemExit('Use separate state and artifact directories outside the checkout.')


def write(name, data):
    REPORT.mkdir(parents=True, exist_ok=True)
    (REPORT / name).write_text(json.dumps(data, indent=2) + '\n', encoding='utf-8')


def secret_values():
    values = [os.environ.get('TESTRIGOR_API_KEY', ''), os.environ.get('ORO_E2E_ADMIN_PASSWORD', '')]
    path = STATE / 'secrets.env'
    if path.exists():
        values += [line.split('=', 1)[1] for line in path.read_text().splitlines() if '=' in line]
    return sorted(set(filter(None, values)), key=len, reverse=True)


def redact(text):
    for value in secret_values():
        text = text.replace(value, '[REDACTED]')
    return text


def command(args):
    return subprocess.run(args, capture_output=True, text=True, check=True).stdout.strip()


def fixture():
    sql = ('SELECT count(*) FROM orocrm_contact; SELECT count(*) FROM orocrm_account; '
           'SELECT count(*) FROM orocrm_task; SELECT count(*) FROM orocrm_call; '
           'SELECT count(*) FROM orocrm_contact_group; '
           "SELECT string_agg(label, '|') FROM (SELECT label FROM orocrm_contact_group ORDER BY id) t;")
    rows = command(['docker', 'exec', 'orocrm-e2e-local-db-1', 'psql', '-U', 'oro_e2e', '-d', 'oro_e2e', '-Atc', sql]).splitlines()
    return {'rows': rows, 'verified_clean': rows == ['0', '0', '0', '0', '2', 'Sales Group|Marketing Group']}


def main():
    mode = sys.argv[1]
    if mode == 'select-source':
        selection = os.environ.get('E2E_APPLICATION_SOURCE', 'checkout') or 'checkout'
        if selection == 'checkout':
            sha, label = command(['git', '-C', str(REPO), 'rev-parse', 'HEAD']), os.environ['E2E_BRANCH']
        elif selection in SOURCES:
            sha, label = SOURCES[selection]
            command(['git', '-C', str(REPO), 'fetch', '--no-tags', 'https://github.com/oroinc/crm-application.git', sha])
            if command(['git', '-C', str(REPO), 'rev-parse', '--verify', sha+'^{commit}']) != sha:
                raise ValueError('Fetched source does not match the pinned revision.')
        else:
            raise ValueError('Unsupported application source.')
        if PROFILE == 'phase4-fixture' and selection == 'release-7.0.4':
            raise ValueError('The release already has compatible constraints; do not apply the development patch.')
        if PROFILE == 'release-fixture' and selection != 'release-7.0.4':
            raise ValueError('Release fixture is restricted to the pinned release source.')
        if DEPENDENCY_PROFILE == 'security-refresh' and (selection != 'release-7.0.4' or PROFILE != 'release-fixture'):
            raise ValueError('Dependency refresh requires the pinned release fixture.')
        with Path(os.environ['GITHUB_ENV']).open('a', encoding='utf-8') as stream:
            stream.write(f'ORO_E2E_SOURCE_REVISION={sha}\nORO_E2E_SOURCE_LABEL={label}\n')
    elif mode == 'prepare':
        password = os.environ['ORO_E2E_ADMIN_PASSWORD']
        # The installer sources this file as Bash and Docker consumes it as dotenv.
        if not re.fullmatch(r'[A-Za-z0-9_-]{20,128}', password):
            raise ValueError('Admin password must use 20-128 URL-safe alphanumeric characters.')
        STATE.mkdir(parents=True, exist_ok=False)
        REPORT.mkdir(parents=True, exist_ok=False)
        values = {'ORO_E2E_DB_PASSWORD': secrets.token_hex(24), 'ORO_USER_PASSWORD': password, 'ORO_SECRET': secrets.token_hex(24)}
        with (STATE / 'secrets.env').open('x', encoding='utf-8') as stream:
            os.chmod(stream.name, 0o600)
            stream.write(''.join(f'{key}={value}\n' for key, value in values.items()))
        (STATE / 'database-image.txt').write_text(DATABASE + '\n', encoding='utf-8')
        if os.environ.get('GITHUB_ACTIONS') == 'true':
            for value in values.values():
                print(f'::add-mask::{value}')
        write('configuration.json', {'scope': os.environ.get('E2E_SCOPE', 'smoke'), 'database_image': DATABASE,
                                     'cli_version': '3.0.0', 'fixture_profile': PROFILE,
                                     'source_patch_sha256': hashlib.sha256(PATCH.read_bytes()).hexdigest() if PATCH else None,
                                     'advisory_exception': PROFILE != 'strict',
                                     'application_source_sha': os.environ.get('ORO_E2E_SOURCE_REVISION'),
                                     'dependency_profile': DEPENDENCY_PROFILE})
    elif mode == 'provenance':
        sha = command(['git', '-C', str(REPO), 'rev-parse', 'HEAD'])
        if sha != os.environ['E2E_COMMIT']:
            raise ValueError('Checked-out source differs from the recorded CI commit.')
        application_sha = (STATE / 'source-sha.txt').read_text().strip()
        if application_sha != os.environ.get('ORO_E2E_SOURCE_REVISION', sha):
            raise ValueError('Built application differs from the selected source.')
        hashes = {str(p.relative_to(REPO)): hashlib.sha256(p.read_bytes()).hexdigest()
                  for p in sorted((REPO / 'tests/E2E').rglob('*')) if p.is_file()}
        hashes['.github/workflows/e2e-tests.yml'] = hashlib.sha256((REPO / '.github/workflows/e2e-tests.yml').read_bytes()).hexdigest()
        before = fixture()
        locks = {p.name: hashlib.sha256(p.read_bytes()).hexdigest() for p in sorted((STATE / 'locks').glob('*')) if p.is_file()}
        lock_path = STATE / 'locks/composer.lock'
        lock_data = json.loads(lock_path.read_text()) if lock_path.exists() else {}
        oro_packages = {p['name']: {'version': p['version'], 'source_reference': p.get('source', {}).get('reference')}
                        for p in lock_data.get('packages', []) if p['name'].startswith('oro/')}
        symfony_packages = {p['name']: p['version'] for p in lock_data.get('packages', []) if p['name'].startswith('symfony/')}
        write('provenance.json', {'application_source_sha': application_sha, 'harness_sha': sha, 'file_sha256': hashes, 'dependency_lock_sha256': locks,
                                 'oro_packages': oro_packages,
                                 'symfony_packages': symfony_packages, 'dependency_profile': DEPENDENCY_PROFILE,
                                 'original_composer_lock_sha256': (STATE / 'locks/original-composer-lock.sha256').read_text().strip() if DEPENDENCY_PROFILE == 'security-refresh' else None,
                                 'fixture_profile': PROFILE,
                                 'source_patch_sha256': hashlib.sha256(PATCH.read_bytes()).hexdigest() if PATCH else None,
                                 'advisory_exception': PROFILE != 'strict',
                                 'application_image': (STATE / 'application-image.txt').read_text().strip(),
                                 'database_image': (STATE / 'database-image.txt').read_text().strip(),
                                 'run_id': os.environ.get('E2E_RUN_ID'), 'run_attempt': os.environ.get('E2E_RUN_ATTEMPT'),
                                 'fixture_before': before})
        if not before['verified_clean']:
            raise ValueError('Fixture is not empty before browser execution.')
    elif mode == 'idle':
        suite = os.environ['TESTRIGOR_SUITE_ID']
        if not re.fullmatch(r'[A-Za-z0-9_-]+', suite):
            raise ValueError('Invalid suite ID.')
        request = urllib.request.Request(f'https://app.testrigor.com/api/v1/apps/{suite}/status',
                                         headers={'auth-token': os.environ['TESTRIGOR_API_KEY'], 'Accept': 'application/json', 'User-Agent': 'node'})
        with urllib.request.urlopen(request, timeout=30) as response:
            status = json.load(response)
        if status.get('status') != 'Finished':
            raise ValueError('Suite is active; do not start a run that would cancel it.')
    elif mode == 'probe':
        context = ssl.create_default_context(cafile=str(STATE / 'tls/localhost-cert.pem'))
        for attempt in range(30):
            try:
                with urllib.request.urlopen('https://localhost:18449/user/login', context=context, timeout=5) as response:
                    if response.status != 200 or b'Username' not in response.read():
                        raise ValueError('Unexpected login response.')
                write('https-probe.json', {'status': 200, 'certificate_trusted': True,
                                          'certificate_sha256': hashlib.sha256((STATE / 'tls/localhost-cert.pem').read_bytes()).hexdigest()})
                break
            except OSError:
                if attempt == 29:
                    raise
                time.sleep(1)
    elif mode == 'redact':
        for line in sys.stdin:
            print(redact(line), end='', flush=True)
    elif mode == 'result':
        expected, exit_code = map(int, sys.argv[2:4])
        path = REPORT / 'junit.xml'
        data = {'expected_cases': expected, 'cli_exit': exit_code, 'junit_available': path.exists()}
        if path.exists():
            xml = redact(path.read_text(encoding='utf-8-sig'))
            path.write_text(xml, encoding='utf-8')
            tree = ET.fromstring(xml)
            cases = list(tree.iter('testcase'))
            data.update(cases=len(cases), failures=len(list(tree.iter('failure'))) + len(list(tree.iter('error'))),
                        skipped=len(list(tree.iter('skipped'))))
        data['fixture_after'] = fixture()
        data['passed'] = (exit_code == 0 and data.get('cases') == expected and data.get('failures') == data.get('skipped') == 0
                          and data['fixture_after']['verified_clean'])
        write('result.json', data)
        if not data['passed']:
            raise ValueError('CLI, exact JUnit scope or fixture cleanup check failed.')
    elif mode == 'collect':
        REPORT.mkdir(parents=True, exist_ok=True)
        audits = sorted((STATE / 'builds').glob('*-audit.json'))
        if audits:
            audit = json.loads(audits[-1].read_text(encoding='utf-8-sig'))
            write('dependency-audit.json', audit)
        proxy_log = STATE / 'proxy.log'
        if proxy_log.exists():
            (REPORT / 'proxy.log').write_text(redact(proxy_log.read_text(encoding='utf-8')), encoding='utf-8')
        result = REPORT / 'result.json'
        failed = not result.exists() or not json.loads(result.read_text()).get('passed')
        if failed and (STATE / 'runtime.env').exists():
            # Read-only diagnostics; never upload runtime.env, TLS keys, DB or raw exports.
            env = os.environ.copy()
            for line in (STATE / 'secrets.env').read_text().splitlines():
                key, value = line.split('=', 1)
                env[key] = value
            env['ORO_E2E_ENV_FILE'] = str(STATE / 'runtime.env')
            env['ORO_E2E_IMAGE'] = 'orocrm-e2e-diagnostics'
            env['ORO_E2E_DB_IMAGE'] = DATABASE
            proc = subprocess.run(['docker', 'compose', '-p', 'orocrm-e2e-local', '-f', str(REPO / 'tests/E2E/docker/compose.yaml'),
                                   'logs', '--tail=100', 'app', 'consumer'], env=env, capture_output=True, text=True)
            (REPORT / 'containers.log').write_text(redact(proc.stdout + proc.stderr), encoding='utf-8')
            application_log = subprocess.run(['docker', 'exec', 'orocrm-e2e-local-app-1', 'tail', '-n', '500',
                                              '/var/www/oro/var/logs/prod.log'], capture_output=True, text=True)
            (REPORT / 'application.log').write_text(redact(application_log.stdout + application_log.stderr), encoding='utf-8')
        # Only publish this allowlist, and sanitize all files before artifact upload.
        allowed = {'configuration.json', 'provenance.json', 'https-probe.json', 'result.json', 'junit.xml', 'cli.log', 'containers.log', 'application.log', 'dependency-audit.json', 'proxy.log'}
        for path in REPORT.iterdir():
            if not path.is_file() or path.name not in allowed or path.is_symlink():
                raise ValueError('Unexpected artifact; refuse upload.')
            path.write_text(redact(path.read_text(encoding='utf-8-sig')), encoding='utf-8')
        print('Artifact allowlist and credential redaction completed.')
    else:
        raise ValueError('Unknown command.')


if __name__ == '__main__':
    try:
        main()
    except Exception as error:
        # HTTP/process exceptions can contain credential-bearing command output.
        print(f'CI support failed: {type(error).__name__}; sensitive details withheld.', file=sys.stderr)
        raise SystemExit(1)
