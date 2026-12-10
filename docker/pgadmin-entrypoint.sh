#!/bin/sh
set -eu

python3 - <<'PY'
import json
import os

server = {
    "Name": "Brisk local PostgreSQL",
    "Group": "Servers",
    "Host": os.environ["DB_HOST"],
    "Port": int(os.environ["DB_PORT"]),
    "MaintenanceDB": os.environ["DB_NAME"],
    "Username": os.environ["DB_USER"],
    "SSLMode": "prefer",
}

with open("/tmp/brisk-pgadmin-servers.json", "w", encoding="utf-8") as servers_file:
    json.dump({"Servers": {"1": server}}, servers_file)
PY

export PGADMIN_SERVER_JSON_FILE=/tmp/brisk-pgadmin-servers.json

if [ -f /var/lib/pgadmin/pgadmin4.db ]; then
    users=$(/venv/bin/python /pgadmin4/setup.py get-users \
        --username "$PGADMIN_DEFAULT_EMAIL" --auth-source internal --json)

    if [ "$users" = "[]" ]; then
        /venv/bin/python /pgadmin4/setup.py add-user \
            "$PGADMIN_DEFAULT_EMAIL" "$PGADMIN_DEFAULT_PASSWORD" \
            --admin --active --json
        /venv/bin/python /pgadmin4/setup.py load-servers \
            "$PGADMIN_SERVER_JSON_FILE" --user "$PGADMIN_DEFAULT_EMAIL"
    else
        /venv/bin/python /pgadmin4/setup.py update-user \
            "$PGADMIN_DEFAULT_EMAIL" --password "$PGADMIN_DEFAULT_PASSWORD" \
            --admin --active --json
    fi
fi

exec /entrypoint.sh "$@"
