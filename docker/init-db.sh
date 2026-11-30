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
