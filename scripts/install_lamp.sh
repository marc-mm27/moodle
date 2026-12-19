#!/bin/bash
# Instal·la Apache, MariaDB i PHP 8.3 amb les extensions que demana Moodle 5.3.
# Ús: sudo ./install_lamp.sh

set -ex

cd "$(dirname "$0")"
export DEBIAN_FRONTEND=noninteractive

# --- 1. Actualització del sistema ---
apt-get update
apt-get upgrade -y

# --- 2. Apache ---
apt-get install -y apache2 curl ca-certificates git openssl

# --- 3. MariaDB ---
# Moodle 5.3 demana MariaDB 11.4 com a mínim. Ubuntu 26.04 porta la 11.8
apt-get install -y mariadb-server mariadb-client

# --- 4. PHP 8.3 i extensions ---
# Ubuntu 26.04 porta PHP 8.5, que no és a la llista de versions de Moodle 5.3.
# PHP 8.3 s'instal·la del repositori del mantenidor dels paquets de PHP.
curl -fsSL https://packages.sury.org/debsuryorg-archive-keyring.deb \
    -o /tmp/debsuryorg-archive-keyring.deb
dpkg -i /tmp/debsuryorg-archive-keyring.deb
cat > /etc/apt/sources.list.d/php.sources <<'FI'
Types: deb
URIs: https://packages.sury.org/php/
Suites: resolute
Components: main
Signed-By: /usr/share/keyrings/debsuryorg-archive-keyring.gpg
FI
apt-get update
# sodium, exif, fileinfo, iconv i openssl ja vénen amb php8.3-common
apt-get install -y php8.3 php8.3-cli libapache2-mod-php8.3 \
    php8.3-mysql php8.3-curl php8.3-gd php8.3-intl php8.3-mbstring \
    php8.3-xml php8.3-zip php8.3-soap php8.3-opcache

# --- 5. Configuració de PHP ---
# Hi ha un php.ini per a la web (apache2) i un per a la consola (cli)
for ini in /etc/php/8.3/apache2/php.ini /etc/php/8.3/cli/php.ini; do
    sed -i -E 's/^;?[[:space:]]*max_input_vars[[:space:]]*=.*/max_input_vars = 5000/' "$ini"
    sed -i -E 's/^upload_max_filesize[[:space:]]*=.*/upload_max_filesize = 64M/' "$ini"
    sed -i -E 's/^post_max_size[[:space:]]*=.*/post_max_size = 64M/' "$ini"
done

# systemd no deixa que Apache faci servir el JIT de les expressions regulars
sed -i -E 's/^;?pcre\.jit[[:space:]]*=.*/pcre.jit = 0/' /etc/php/8.3/apache2/php.ini

# --- 6. Engega els serveis i els deixa activats a l'inici ---
systemctl enable --now mariadb
systemctl enable apache2
systemctl restart apache2

# --- 7. Comprovacions ---
php -v
php -i | grep max_input_vars
mariadb --version
