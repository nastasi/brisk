#!/bin/sh
set -eu

date_now="$(date +%s)"
prefix="${PFX:-bsk_}"
skip_pattern='^DROP.*([^-]...|.[^-]..|..[^M].|...[^F])$|^ALTER TABLE.* DROP .*([^-]...|.[^-]..|..[^M].|...[^F])$|^DELETE .*([^-]...|.[^-]..|..[^M].|...[^F])$|--MB$'

for sql_file in /opt/brisk/sql/sql.d/[0-9]*.sql; do
    case "$sql_file" in
        *_*.sql) continue ;;
    esac

    echo "Applying $(basename "$sql_file")"
    sed \
        -e "s/#PFX#/${prefix}/g" \
        -e "s/#NOW#/${date_now}/g" \
        "$sql_file" |
        grep -Ev "$skip_pattern" |
        psql \
            --username "$POSTGRES_USER" \
            --dbname "$POSTGRES_DB" \
            --set ON_ERROR_STOP=1
done

case "${BRISK_CREATE_TEST_USERS:-false}" in
true)
    echo "Creating Brisk bot test users"
    psql \
        --username "$POSTGRES_USER" \
        --dbname "$POSTGRES_DB" \
        --set ON_ERROR_STOP=1 <<SQL
WITH test_users AS (
    SELECT nextval('${prefix}users_code_seq') AS code, n
    FROM generate_series(1, 4) AS series(n)
)
INSERT INTO ${prefix}users (code, login, pass, email, type, tos_vers, guar_code)
SELECT code,
       'load' || to_char(n, 'FM000'),
       md5('load' || to_char(n, 'FM000')),
       'load' || to_char(n, 'FM000') || '@example.invalid',
       65536,
       '1.4',
       code
FROM test_users;
SQL
    ;;
false)
    ;;
*)
    echo "BRISK_CREATE_TEST_USERS must be true or false." >&2
    exit 1
    ;;
esac
