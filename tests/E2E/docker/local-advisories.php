<?php

// Permit only the observed Twig advisories during local resolution, retaining audit output.
$advisories = [
    'PKSA-tfq6-ydd8-dhbf', 'PKSA-v6ry-d7gg-9dnc', 'PKSA-dq27-x2jc-ksbp',
    'PKSA-szz8-81wy-3x8z', 'PKSA-2xyw-sdzb-ywxg', 'PKSA-hjpc-r7p2-zyfx',
    'PKSA-hs2m-ms65-2zgg', 'PKSA-k9x8-rxqp-rkb4',
];
if (($argv[1] ?? '') === '--verify-audit') {
    $audit = json_decode(
        file_get_contents(__DIR__ . '/../../../e2e-composer-audit.json'),
        true,
        flags: JSON_THROW_ON_ERROR
    );
    if (!isset($audit['advisories']) || !is_array($audit['advisories'])) {
        throw new RuntimeException('Composer did not return a usable advisory report.');
    }
    foreach ($audit['advisories'] as $package => $findings) {
        foreach ($findings as $finding) {
            if (
                ($argv[2] ?? '0') !== '1' || $package !== 'twig/twig'
                || !in_array($finding['advisoryId'] ?? '', $advisories, true)
            ) {
                throw new RuntimeException('Unapproved dependency advisory: ' . $package);
            }
        }
    }
    exit(0);
}
$file = __DIR__ . '/../../../composer.json';
$composer = json_decode(file_get_contents($file), true, flags: JSON_THROW_ON_ERROR);
foreach ($advisories as $advisory) {
    $composer['config']['policy']['advisories']['ignore-id'][$advisory] = [
        'on-block' => true,
        'on-audit' => false,
        'reason' => 'Explicitly approved isolated E2E fixture exception; retain the audit finding.',
    ];
}
file_put_contents($file, json_encode($composer, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES) . "\n");
