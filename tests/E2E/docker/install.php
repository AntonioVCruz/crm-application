<?php

use Symfony\Bundle\FrameworkBundle\Console\Application;
use Symfony\Component\Console\Input\ArrayInput;
use Symfony\Component\Console\Output\ConsoleOutput;
use Symfony\Component\Dotenv\Dotenv;

// Pass the installer password in memory, never in the operating system argument list.
$root = dirname(__DIR__, 3);
chdir($root);
// Oro uses argv[0] to spawn isolated child commands; they must run the real console.
$_SERVER['argv'][0] = $root . '/bin/console';
require $root . '/vendor/autoload.php';
(new Dotenv())->bootEnv($root . '/.env-app');
$options = ['command' => 'oro:install', '--no-interaction' => true, '--timeout' => '1800'];
foreach (
    [
        'user-name' => 'ORO_USER_NAME', 'user-email' => 'ORO_USER_EMAIL',
        'user-firstname' => 'ORO_USER_FIRSTNAME', 'user-lastname' => 'ORO_USER_LASTNAME',
        'user-password' => 'ORO_USER_PASSWORD', 'sample-data' => 'ORO_SAMPLE_DATA',
        'organization-name' => 'ORO_ORGANIZATION_NAME', 'language' => 'ORO_LANGUAGE',
        'formatting-code' => 'ORO_FORMATTING_CODE', 'application-url' => 'ORO_APP_URL',
    ] as $option => $variable
) {
    $value = getenv($variable);
    if ($value === false || $value === '') {
        throw new RuntimeException('Missing installer setting: ' . $variable);
    }
    $options['--' . $option] = $value;
}
$application = new Application(new AppKernel('prod', false));
$application->setAutoExit(false);
exit($application->run(new ArrayInput($options), new ConsoleOutput()));
