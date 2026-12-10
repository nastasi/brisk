FROM postgres:17

COPY brisk/sql/ /opt/brisk/sql/
COPY brisk/docker/init-db.sh /docker-entrypoint-initdb.d/10-brisk.sh

RUN chmod 755 /docker-entrypoint-initdb.d/10-brisk.sh
