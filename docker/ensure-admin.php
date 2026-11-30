<?php

declare(strict_types=1);

$login = getenv('BRISK_ADMIN_LOGIN') ?: '';
$password = getenv('BRISK_ADMIN_PASSWORD') ?: '';
$email = getenv('BRISK_ADMIN_EMAIL') ?: '';

if ($login === '' && $password === '' && $email === '') {
    fwrite(STDOUT, "Admin bootstrap skipped: admin settings are empty.\n");
    exit(0);
}

if ($login === '' || $password === '' || $email === '') {
    fwrite(STDERR, "Admin bootstrap requires BRISK_ADMIN_LOGIN, BRISK_ADMIN_PASSWORD, and BRISK_ADMIN_EMAIL.\n");
    exit(1);
}

$config_path = $argv[1] ?? '/var/www/html/Etc/brisk_spu.conf.pho';
if (!is_file($config_path)) {
    fwrite(STDERR, "Admin bootstrap could not find Brisk's generated configuration.\n");
    exit(1);
}

$DOCUMENT_ROOT = dirname(dirname($config_path));
require $config_path;

$connection = pg_connect($G_dbauth);
if ($connection === false) {
    fwrite(STDERR, "Admin bootstrap could not connect to PostgreSQL.\n");
    exit(1);
}

try {
    if (pg_query($connection, 'BEGIN') === false) {
        throw new RuntimeException(pg_last_error($connection));
    }

    $existing = pg_query_params(
        $connection,
        'SELECT code, type FROM bsk_users WHERE lower(login) = lower($1) FOR UPDATE',
        [$login],
    );
    if ($existing === false) {
        throw new RuntimeException(pg_last_error($connection));
    }

    if (pg_num_rows($existing) > 0) {
        $user = pg_fetch_assoc($existing);
        if ((((int) $user['type']) & 0x400000) === 0) {
            throw new RuntimeException('The configured admin login already belongs to a non-admin account.');
        }

        if (pg_query($connection, 'COMMIT') === false) {
            throw new RuntimeException(pg_last_error($connection));
        }

        fwrite(STDOUT, "Configured admin account already exists.\n");
        exit(0);
    }

    $inserted = pg_query_params(
        $connection,
        "INSERT INTO bsk_users (login, pass, email, type, guar_code)
         VALUES (lower($1), md5($2), $3, CAST(X'00450000' AS integer), NULL)
         RETURNING code",
        [$login, $password, $email],
    );
    if ($inserted === false) {
        throw new RuntimeException(pg_last_error($connection));
    }

    $code = pg_fetch_result($inserted, 0, 'code');
    $guarantor = pg_query_params(
        $connection,
        'UPDATE bsk_users SET guar_code = $1 WHERE code = $1',
        [$code],
    );
    if ($guarantor === false) {
        throw new RuntimeException(pg_last_error($connection));
    }

    if (pg_query($connection, 'COMMIT') === false) {
        throw new RuntimeException(pg_last_error($connection));
    }

    fwrite(STDOUT, "Configured admin account created.\n");
} catch (Throwable $error) {
    pg_query($connection, 'ROLLBACK');
    fwrite(STDERR, "Admin bootstrap failed: {$error->getMessage()}\n");
    exit(1);
}
