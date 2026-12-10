<?php

declare(strict_types=1);

function required_env(string $name): string
{
    $value = getenv($name);
    if ($value === false || $value === '') {
        throw new RuntimeException("Required environment variable $name is not set.");
    }

    return $value;
}

function libpq_conninfo_quote(string $value): string
{
    return "'" . str_replace(["\\", "'"], ["\\\\", "\\'"], $value) . "'";
}

$source = '/opt/brisk/web/Obj/brisk.conf-templ.pho';
$destination = $argv[1] ?? $source;
$config = file_get_contents($source);

if ($config === false) {
    throw new RuntimeException("Cannot read Brisk's configuration template.");
}

$db_auth = implode(' ', [
    'host=' . libpq_conninfo_quote(required_env('DB_HOST')),
    'port=' . libpq_conninfo_quote(required_env('DB_PORT')),
    'dbname=' . libpq_conninfo_quote(required_env('DB_NAME')),
    'user=' . libpq_conninfo_quote(required_env('DB_USER')),
    'password=' . libpq_conninfo_quote(required_env('DB_PASSWORD')),
    'options=' . libpq_conninfo_quote('--client_encoding=UTF8'),
]);

$replacements = [
    '/^\$G_dbauth\s*=.*;$/m' =>
        '$G_dbauth = ' . var_export($db_auth, true) . ';',
    '/^\$G_proto\s*=.*;$/m' => '$G_proto = "http";',
    '/^\$G_domain\s*=.*;$/m' => '$G_domain = "localhost";',
    '/^\$G_crypt_key\s*=.*;$/m' =>
        '$G_crypt_key = ' . var_export(required_env('BRISK_CRYPT_KEY'), true) . ';',
    '/^\$G_alarm_passwd\s*=.*;$/m' =>
        '$G_alarm_passwd = ' . var_export(required_env('BRISK_ALARM_PASSWORD'), true) . ';',
    '/^\$G_is_local\s*=.*;$/m' => '$G_is_local = TRUE;',
];

foreach ($replacements as $pattern => $replacement) {
    $count = 0;
    $config = preg_replace_callback(
        $pattern,
        static fn() => $replacement,
        $config,
        1,
        $count
    );

    if ($config === null || $count !== 1) {
        throw new RuntimeException("Could not configure Brisk setting: $pattern");
    }
}

if (file_put_contents($destination, $config) === false) {
    throw new RuntimeException("Cannot write Brisk's configuration.");
}
