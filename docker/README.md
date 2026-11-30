# Local Docker environment

This Compose setup is for local development only. It starts PostgreSQL,
PHP-FPM, the Brisk game daemon, and nginx. The web server is available only
on this computer at <http://localhost:8081/brisk/>.

From the repository root:

```sh
cp .env.example .env
# Generate three values, then put each in the matching .env entry.
for key in DB_PASSWORD BRISK_CRYPT_KEY BRISK_ALARM_PASSWORD; do
  printf '%s=' "$key"
  openssl rand -hex 32
done
docker compose up --build -d
docker compose ps
docker compose logs -f
```

The database schema is loaded on the first start. The `brisk-img` repository
must remain beside this repository so the image build can include its assets.
Database connection settings (`DB_HOST`, `DB_PORT`, `DB_NAME`, and `DB_USER`)
and the database password are read from `.env`, which is ignored by Git.
PostgreSQL is also published on `127.0.0.1:5433` for local database tools; set
`DB_HOST_PORT` in `.env` to choose another host port. Brisk application secrets
are used to generate `Etc/brisk_spu.conf.pho` at container startup, using the
same `$G_dbauth` connection-string setting as a traditional Brisk install.
The app and daemon read that generated file; `.env` is not read by Brisk
directly. To create an admin account automatically, set `BRISK_ADMIN_LOGIN`,
`BRISK_ADMIN_PASSWORD`, and
`BRISK_ADMIN_EMAIL` there. If all three are empty, admin creation is skipped;
if only some are set, startup fails with an error. Do not expose this
development setup to a network or use it for production.

The configured account is added only if its login does not already exist. An
existing non-admin account with that login is not promoted, and an existing
admin's password or email is not changed on later starts. The application
currently stores passwords using its legacy MD5 scheme, so use a unique,
strong local password.

Stop the containers while keeping database and daemon data:

```sh
docker compose down
```

The named volumes preserve database data and daemon state between starts.

## Reset and reinstall from scratch

This removes the Compose containers, network, and named volumes. **All local
database contents and Brisk state, including the admin account, will be
permanently deleted.** The `.env` file and source files are not deleted, so
the stack will be recreated using the same settings and admin credentials.

From the repository root, run:

```sh
docker compose down --volumes --remove-orphans
docker compose up --build -d
```
