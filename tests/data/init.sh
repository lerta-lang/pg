#!/bin/sh
# The users of the tests, one for each way to authenticate, the database that they share, and TLS
# with the certificate of tests/data, whose key the server reads only as its own.
set -e
cp /test/server.pem /test/server.key "$PGDATA"
chmod 600 "$PGDATA/server.key"
cat >> "$PGDATA/postgresql.conf" <<CONF
ssl = on
ssl_cert_file = 'server.pem'
ssl_key_file = 'server.key'
CONF
cat > "$PGDATA/pg_hba.conf" <<HBA
local all all trust
hostssl all tls all scram-sha-256
host all tls all reject
host all clear all password
host all md5 all md5
host all trusted all trust
host all all all scram-sha-256
HBA
psql -v ON_ERROR_STOP=1 -U postgres <<SQL
CREATE USER scram PASSWORD 'scram secret';
CREATE USER tls PASSWORD 'tls secret';
CREATE USER clear PASSWORD 'clear secret';
CREATE USER trusted;
SET password_encryption = 'md5';
CREATE USER md5 PASSWORD 'md5 secret';
CREATE DATABASE lerta_test OWNER scram;
GRANT ALL ON DATABASE lerta_test TO tls, clear, trusted, md5;
SQL
