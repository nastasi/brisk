# Local Docker environment

This Compose setup is for local development only. It starts PostgreSQL,
PHP-FPM, the Brisk game daemon, and nginx. The web server is available only
on this computer at <http://localhost:8081/brisk/> and
<https://localhost:8444/brisk/>.

The `brisk-img` repository must remain beside this repository so the image
build can include its assets. Do not expose this development setup to a network
or use it for production.

## Get started

From the repository root, create `.env`, generate the three secrets, then
start the standard services:

```sh
cp .env.example .env
for key in DB_PASSWORD BRISK_CRYPT_KEY BRISK_ALARM_PASSWORD; do
  printf '%s=' "$key"
  openssl rand -hex 32
done
docker compose up --build -d
docker compose ps
docker compose logs -f
```

Put each generated value in the matching `.env` entry. The database schema is
loaded on the first start.

## Configure Brisk and PostgreSQL

Database connection settings (`DB_HOST`, `DB_PORT`, `DB_NAME`, and `DB_USER`)
and the database password are read from `.env`, which is ignored by Git.
PostgreSQL is also published on `127.0.0.1:5433` for local database tools; set
`DB_HOST_PORT` in `.env` to choose another host port.

Brisk application secrets are used at container startup to generate
`Etc/brisk_spu.conf.pho`, including the `$G_dbauth` connection string used by
the app and daemon. Brisk reads that generated file rather than `.env`
directly.

To create a Brisk administrator account automatically, set
`BRISK_ADMIN_LOGIN`, `BRISK_ADMIN_PASSWORD`, and `BRISK_ADMIN_EMAIL` in `.env`.
If all three are empty, account creation is skipped; if only some are set,
startup fails. The account is added only if its login does not already exist.
An existing non-admin account is not promoted, and an existing admin's
password or email is not changed on later starts. The application uses its
legacy MD5 password scheme, so use a unique, strong local password.

Set `BRISK_PLAYERS_N` and `BRISK_CARD_HAND` to configure the game. They default
to 5 players and 8 cards per hand; the installer accepts 3 or 5 players and 2
through 8 cards. At startup, PHP-FPM applies these settings to the shared web
volume before the daemon starts. After changing either value, restart the
stack:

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
