#!/bin/bash

set -e

DB_NAME="moodle"
DB_USER="moodleuser"
DB_PASS="mod123"
MARIADB_CONF="/etc/mysql/mariadb.conf.d/50-server.cnf"

echo "=== Update & Upgrade System ==="
apt update && apt upgrade -y

echo "=== Install MariaDB & phpMyAdmin ==="
apt install mariadb-server phpmyadmin -y

echo "=== Start & Enable MariaDB ==="
systemctl enable mariadb
systemctl start mariadb

echo "=== Configure Database & User ==="
mysql <<EOF
CREATE DATABASE IF NOT EXISTS ${DB_NAME}
DEFAULT CHARACTER SET utf8mb4
COLLATE utf8mb4_unicode_ci;

CREATE USER IF NOT EXISTS '${DB_USER}'@'%' IDENTIFIED BY '${DB_PASS}';
GRANT ALL PRIVILEGES ON ${DB_NAME}.* TO '${DB_USER}'@'%';
FLUSH PRIVILEGES;
EOF

echo "=== Configure MariaDB bind-address ==="
if grep -q "^bind-address" "$MARIADB_CONF"; then
    sed -i 's/^bind-address.*/bind-address = 0.0.0.0/' "$MARIADB_CONF"
else
    echo "bind-address = 0.0.0.0" >> "$MARIADB_CONF"
fi

echo "=== Restart MariaDB ==="
service mariadb restart

echo "=== DONE ==="
echo "Database Moodle siap digunakan."
