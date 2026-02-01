#!/bin/bash

set -e

echo "=== Update & Upgrade System ==="
apt update && apt upgrade -y

echo "=== Install Apache & PHP Modules ==="
apt install apache2 libapache2-mod-php \
php php-mysql php-mbstring php-intl php-soap php-zip php-gd php-curl php-xml -y

echo "=== Detect Installed PHP Version ==="
PHP_VERSION=$(php -r 'echo PHP_MAJOR_VERSION.".".PHP_MINOR_VERSION;')
PHP_INI="/etc/php/${PHP_VERSION}/apache2/php.ini"

if [ ! -f "$PHP_INI" ]; then
    echo "php.ini tidak ditemukan di $PHP_INI"
    exit 1
fi

echo "PHP version detected: $PHP_VERSION"
echo "Using php.ini at: $PHP_INI"

echo "=== Enable Root Login SSH ==="
SSHD_CONFIG="/etc/ssh/sshd_config"
if grep -q "^PermitRootLogin" $SSHD_CONFIG; then
    sed -i 's/^PermitRootLogin.*/PermitRootLogin yes/' $SSHD_CONFIG
else
    echo "PermitRootLogin yes" >> $SSHD_CONFIG
fi
service ssh restart

echo "=== Extract Moodle ==="
cd /var/www
if [ ! -f moodle-latest-501.tgz ]; then
    echo "File moodle-latest-501.tgz tidak ditemukan di /var/www"
    exit 1
fi
tar zxvf moodle-latest-501.tgz

echo "=== Configure Apache DocumentRoot ==="
APACHE_CONF="/etc/apache2/sites-available/000-default.conf"
sed -i 's#DocumentRoot /var/www/html#DocumentRoot /var/www/moodle/public#g' $APACHE_CONF

echo "=== Create moodledata directory ==="
mkdir -p /var/www/moodledata

echo "=== Set Permissions (Moodle Proper Permissions) ==="
chown -R www-data:www-data /var/www/moodle /var/www/moodledata
find /var/www/moodle -type d -exec chmod 755 {} \;
find /var/www/moodle -type f -exec chmod 644 {} \;
chmod -R 777 /var/www/moodledata


echo "=== Configure PHP max_input_vars ==="
if grep -q "^max_input_vars" "$PHP_INI"; then
    sed -i 's/^max_input_vars = .*/max_input_vars = 5000/' "$PHP_INI"
else
    echo "max_input_vars = 5000" >> "$PHP_INI"
fi


set -e

MOODLE_DIR="/var/www/moodle"
MOODLEDATA="/var/www/moodledata"
WWWROOT="http://192.168.2.2"

DB_TYPE="mariadb"
DB_HOST="192.168.2.3"
DB_NAME="moodle"
DB_USER="moodleuser"
DB_PASS="mod123"
DB_PREFIX="mdl_"

ADMIN_USER="admin"
ADMIN_PASS="Admin123#"
ADMIN_EMAIL="admin@example.com"

SITE_FULLNAME="UKK 2026"
SITE_SHORTNAME="UKK"

LANG="en"

php ${MOODLE_DIR}/admin/cli/install.php \
  --lang=${LANG} \
  --chmod=2777 \
  --wwwroot=${WWWROOT} \
  --dataroot=${MOODLEDATA} \
  --dbtype=${DB_TYPE} \
  --dbhost=${DB_HOST} \
  --dbname=${DB_NAME} \
  --dbuser=${DB_USER} \
  --dbpass=${DB_PASS} \
  --prefix=${DB_PREFIX} \
  --fullname="${SITE_FULLNAME}" \
  --shortname="${SITE_SHORTNAME}" \
  --adminuser=${ADMIN_USER} \
  --adminpass=${ADMIN_PASS} \
  --adminemail=${ADMIN_EMAIL} \
  --agree-license \
  --non-interactive


echo "=== Restart Apache ==="
service apache2 restart

echo "=== DONE ==="
echo "Akses browser untuk instalasi Moodle."
