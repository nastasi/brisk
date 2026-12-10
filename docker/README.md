# Local Docker environment

This Compose setup is for local development only. It starts PostgreSQL,
PHP-FPM, the Brisk game daemon, and nginx.

The `brisk-img` repository must remain beside this repository so the image
build can include its assets. Do not expose this development setup to a network
or use it for production.

## Get started

From the repository root, create `.env`, generate the three secrets, then
start the standard services:

```sh
cp .env.example .env
```

Put each generated value in the matching `.env` entry.

```sh
for key in DB_PASSWORD BRISK_CRYPT_KEY BRISK_ALARM_PASSWORD; do
  printf '%s=' "$key"
  openssl rand -hex 32
done
```

Start the stack in detached mode.

```sh
docker compose up --build -d
docker compose ps
docker compose logs -f
```

The database schema is loaded on the first start.

### Connect to the game

Once the containers are running, the game is available only on this computer at:

- <https://localhost:8444/brisk/> (HTTPS self-signed certificate)
- <http://localhost:8081/brisk/> (HTTP, no certificate)

## Configure Brisk and PostgreSQL

Set the following values in `.env` before starting the stack. The `.env` file is read by Docker Compose and passed to the containers as environment variables. The
values are also used to generate the `Etc/brisk_spu.conf.pho` file, which is read by the Brisk application and daemon.
Brisk reads that generated file rather than `.env` directly.

| Parameter                  | Description                                                                     | Default / notes                                                                                                                             |
|----------------------------|---------------------------------------------------------------------------------|---------------------------------------------------------------------------------------------------------------------------------------------|
| `DB_HOST`                  | PostgreSQL host used by the containers.                                         | Required; use the Compose service name `db`.                                                                                                |
| `DB_PORT`                  | PostgreSQL port inside the Docker network.                                      | Required; normally `5432`.                                                                                                                  |
| `DB_HOST_PORT`             | Host port published for local database tools.                                   | Optional; defaults to `5433` and is bound to this computer only.                                                                            |
| `DB_NAME`                  | Name of the database used by Brisk.                                             | Required.                                                                                                                                   |
| `DB_USER`                  | PostgreSQL role used by Brisk.                                                  | Required; created on the first start with an empty database volume.                                                                         |
| `DB_PASSWORD`              | Password for the `DB_USER` PostgreSQL role.                                     | Required.                                                                                                                                   |
| `PGADMIN_HOST_PORT`        | Host port used to access pgAdmin.                                               | Required only when starting the optional pgAdmin service; bound to this computer only.                                                      |
| `PGADMIN_DEFAULT_EMAIL`    | Email used to sign in to pgAdmin.                                               | Required only when starting the optional pgAdmin service; this is not a PostgreSQL username.                                                |
| `PGADMIN_DEFAULT_PASSWORD` | Password used to sign in to pgAdmin.                                            | Required only when starting the optional pgAdmin service; separate from the PostgreSQL password.                                            |
| `BRISK_CRYPT_KEY`          | Secret used for Brisk's cryptographic key.                                      | Required; use a strong random value.                                                                                                        |
| `BRISK_ALARM_PASSWORD`     | Secret used by Brisk for privileged operations and related verification hashes. | Required; use a strong random value.                                                                                                        |
| `BRISK_ADMIN_LOGIN`        | Login for an optional Brisk administrator account created at startup.           | Optional; configure together with `BRISK_ADMIN_PASSWORD` and `BRISK_ADMIN_EMAIL`.                                                           |
| `BRISK_ADMIN_PASSWORD`     | Password for the optional Brisk administrator account.                          | Optional; configure all three `BRISK_ADMIN_*` values together.                                                                              |
| `BRISK_ADMIN_EMAIL`        | Email associated with the optional Brisk administrator account.                 | Optional; configure all three `BRISK_ADMIN_*` values together.                                                                              |
| `BRISK_PLAYERS_N`          | Number of players per table.                                                    | Defaults to `5`; accepted values are `3` or `5`.                                                                                            |
| `BRISK_CARD_HAND`          | Number of cards per hand.                                                       | Defaults to `8`; accepted values are `2` through `8`.                                                                                       |
| `BRISK_CREATE_TEST_USERS`  | Creates the `load001` through `load004` accounts used by the bot test scripts.  | Accepts `true` or `false`; defaults to `false`. Set to `true` before the first database initialization. Their passwords match their logins. |
| `XDEBUG_MODE`              | Enables or disables Xdebug.                                                     | Defaults to `off`; use `debug` when configuring a debugging session.                                                                        |

#### Brisk administrator account

If all three `BRISK_ADMIN_*` values are empty, account creation is skipped; if
only some are set, startup fails. The account is added only if its login does
not already exist. An existing non-admin account is not promoted, and an
existing admin's password or email is not changed on later starts. The
application uses its legacy MD5 password scheme, so use a unique, strong local
password.

#### Brisk game settings

At startup, PHP-FPM applies `BRISK_PLAYERS_N` and `BRISK_CARD_HAND` to the
shared web volume before the daemon starts.

### Change settings and restart

After changing either value, restart the stack:

```sh
docker compose down
docker compose up --build -d
```

## HTTPS

HTTPS on port 8444 uses a self-signed certificate generated inside the nginx
container. Browsers will warn that the certificate is not trusted; this is
expected for local development. The certificate and private key are not stored
in the repository.

## pgAdmin

pgAdmin is optional and is not started by the standard Compose command. Set
`PGADMIN_HOST_PORT`, `PGADMIN_DEFAULT_EMAIL`, and
`PGADMIN_DEFAULT_PASSWORD` to non-empty values in `.env`, then start it from
the repository root:

```sh
docker compose -f docker-compose.yml -f docker-compose.pgadmin.yml up --build -d
```

Open `http://localhost:<PGADMIN_HOST_PORT>` and sign in with
`PGADMIN_DEFAULT_EMAIL` and `PGADMIN_DEFAULT_PASSWORD`. These credentials are
separate from the PostgreSQL and Brisk administrator credentials. On every
container start, pgAdmin creates the configured account if it is missing, or
updates its password and ensures it has administrator access. Other accounts
and data in the pgAdmin volume are preserved.

A `Brisk local PostgreSQL` server entry is provisioned from the database
settings in `.env`; its host is the Compose service name, not `localhost`.
Because the server import format does not include database passwords, enter
`DB_PASSWORD` the first time you connect (and save it in pgAdmin if desired).
When pgAdmin is enabled, include both Compose files in subsequent commands.

To reapply the credentials in `.env` without deleting pgAdmin data, recreate
only its container:

```sh
docker compose -f docker-compose.yml -f docker-compose.pgadmin.yml up -d --force-recreate pgadmin
```

To reset pgAdmin's saved accounts, servers, and preferences while preserving
the PostgreSQL database and Brisk state, remove only its named volume:

```sh
docker compose -f docker-compose.yml -f docker-compose.pgadmin.yml stop pgadmin
docker compose -f docker-compose.yml -f docker-compose.pgadmin.yml rm -f pgadmin
docker volume rm brisk_pgadmin-data
docker compose -f docker-compose.yml -f docker-compose.pgadmin.yml up -d pgadmin
```

The last command initializes pgAdmin again using the current `.env`
credentials. The volume name assumes the default Compose project name `brisk`.

## Test match with bots

The test scripts can seat four bots at table 4 and wait for a fifth, human
player. Set `BRISK_CREATE_TEST_USERS=true` in `.env` before the first database
initialization to create the required `load001` through `load004` accounts;
each account's password is the same as its login. This setting only applies
when PostgreSQL initializes an empty data volume. For an existing database,
create the test accounts using the SQL instructions in
[`test/load/README`](../test/load/README).

On macOS, install GNU coreutils and make its commands available before running
the scripts:

```sh
brew install coreutils
export PATH="$(brew --prefix coreutils)/libexec/gnubin:$PATH"
```

From the repository root, start the bots in one terminal:

```sh
./test/load/sit4.sh 4
```

When the script reports that the four players are waiting, open
<https://localhost:8444/brisk/>, sign in with a fifth Brisk account, and join
table 4. The HTTPS certificate is self-signed; accept the browser warning for
this local setup.

In a second terminal, start the bot driver:

```sh
./test/load/play_human.sh 4
```

The bots pass during the auction and play cards; make the call from the browser
to continue the hand. When finished, press Ctrl-C in the terminal running
`sit4.sh`; its cleanup trap stops the background streams. `play_human.sh` exits
when the hand is done or after its idle timeout; press Ctrl-C to stop it sooner.

## PHP debugging with PhpStorm

Xdebug is installed in the PHP image but disabled by default. From the
repository root, start the standard stack with debugging enabled:

```sh
XDEBUG_MODE=debug docker compose up --build -d
```

In PhpStorm, enable **Start Listening for PHP Debug Connections** and add a PHP
server named `brisk-docker`, with host `localhost`, port `8444`, and the Xdebug
debugger. Set a path mapping from the repository's `web/` directory to
`/var/www/html/brisk/` in the container. The IDE listens on port 9003; no Docker
port mapping is needed because Xdebug connects from the container to the IDE.

Set a breakpoint in `web/briskin5/index_wr.php`, for example at the card
validation around line 420. Keep `sit4.sh` running, then start the bot driver
with its opt-in trigger:

```sh
BRISK_XDEBUG=1 ./test/load/play_human.sh 4
```

The trigger is sent only with card-play requests. When done, stop and restart
the stack without `XDEBUG_MODE=debug` to return to the default disabled mode:

```sh
docker compose down
docker compose up -d
```

## Stop and reset

Stop the containers while keeping database and daemon data:

```sh
docker compose down
```

Named volumes preserve database data and daemon state between starts.

### Reset the stack

To reset the standard stack from scratch, remove its containers, network, and
named volumes. **This permanently deletes all local database contents and
Brisk state, including the Brisk administrator account.** The `.env` file and
source files are not deleted:

```sh
docker compose down --volumes --remove-orphans
docker compose up --build -d
```

If pgAdmin is running and should also be reset, include its Compose file in
both commands:

```sh
docker compose -f docker-compose.yml -f docker-compose.pgadmin.yml down --volumes --remove-orphans
docker compose -f docker-compose.yml -f docker-compose.pgadmin.yml up --build -d
```
