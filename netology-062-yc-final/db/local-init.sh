#!/usr/bin/env bash
set +x
set -euo pipefail

password=$(< /run/secrets/db_password)
if [[ ! $password =~ ^[a-f0-9]{64}$ ]]; then
    printf '%s\n' 'Expected a local app password from openssl rand -hex 32' >&2
    exit 1
fi
export MYSQL_PWD="$MYSQL_ROOT_PASSWORD"
mysql --protocol=socket -uroot virtd < /opt/capstone/init.sql
mysql --protocol=socket -uroot virtd <<SQL
CREATE USER 'app'@'%' IDENTIFIED BY '$password';
GRANT SELECT, INSERT ON virtd.* TO 'app'@'%';
SQL
