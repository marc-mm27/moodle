#!/bin/bash
# Descarrega, instal·la i configura Moodle 5.3 amb el tema fill del centre.
# Abans: install_lamp.sh i setup_https_autosignat.sh
# Ús: sudo ./deploy_moodle.sh

set -ex

cd "$(dirname "$0")"
REPO="$(cd .. && pwd)"
set +x              # no mostrar les contrasenyes per pantalla
source .env
set -x

# --- 1. Codi de Moodle ---
# La branca MOODLE_503_STABLE del repositori oficial té sempre la darrera 5.3.x
if [ ! -d "$MOODLE_DIR" ]; then
    git clone --depth 1 --branch "$MOODLE_BRANCA" \
        https://github.com/moodle/moodle.git "$MOODLE_DIR"
fi

# --- 2. Tema fill del centre ---
rm -rf "$MOODLE_DIR/public/theme/elmeucentre"
cp -r "$REPO/theme/elmeucentre" "$MOODLE_DIR/public/theme/elmeucentre"

# Apache llegeix el codi però no el pot modificar
chown -R root:root "$MOODLE_DIR"
chmod -R u=rwX,go=rX "$MOODLE_DIR"

# A partir d'aquí es treballa des de la carpeta de Moodle: www-data no pot entrar
# a /home/user i les ordres de sudo donarien un avís de permisos
cd "$MOODLE_DIR"

# --- 3. Carpeta de dades, fora de la carpeta web ---
install -d -o www-data -g www-data -m 0770 "$MOODLE_DADES"

# --- 4. Base de dades i usuari ---
set +x
mariadb <<SQL
CREATE DATABASE IF NOT EXISTS \`$BD_NOM\`
    DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE USER IF NOT EXISTS '$BD_USUARI'@'localhost' IDENTIFIED BY '$BD_CONTRASENYA';
ALTER USER '$BD_USUARI'@'localhost' IDENTIFIED BY '$BD_CONTRASENYA';
GRANT ALL PRIVILEGES ON \`$BD_NOM\`.* TO '$BD_USUARI'@'localhost';
SQL
set -x

# --- 5. Host virtual d'Apache ---
# conf/moodle.conf és una plantilla: aquí s'hi posen el domini i la carpeta
sed -e "s|__DOMINI__|$DOMINI|g" -e "s|__MOODLE_DIR__|$MOODLE_DIR|g" \
    "$REPO/conf/moodle.conf" > /etc/apache2/sites-available/moodle.conf
a2enmod ssl
a2dissite 000-default
a2ensite moodle
apache2ctl configtest
systemctl restart apache2

# --- 6. Instal·lació de Moodle per consola ---
# config.php es crea a l'arrel de Moodle, on www-data no pot escriure: per això
# la carpeta canvia de propietari només mentre dura la instal·lació.
# --chmod=770: a Ubuntu 26.04, systemd no deixa que Apache creï carpetes amb el bit
# setgid (2770 o 2777, el valor per defecte de Moodle)
if [ ! -f "$MOODLE_DIR/config.php" ]; then
    chown www-data "$MOODLE_DIR"
    set +x
    sudo -u www-data php "$MOODLE_DIR/admin/cli/install.php" \
        --non-interactive --agree-license \
        --lang="$MOODLE_IDIOMA" \
        --wwwroot="https://$DOMINI" \
        --dataroot="$MOODLE_DADES" --chmod=770 \
        --dbtype=mariadb --dbhost=localhost \
        --dbname="$BD_NOM" --dbuser="$BD_USUARI" --dbpass="$BD_CONTRASENYA" \
        --fullname="$MOODLE_NOM" --shortname="$MOODLE_NOM_CURT" \
        --adminuser="$MOODLE_ADMIN" --adminpass="$MOODLE_ADMIN_CONTRASENYA" \
        --adminemail="$MOODLE_ADMIN_CORREU"
    set -x

    # Avisa Moodle que el router (FallbackResource) ja està configurat
    sed -i "/require_once.*setup\.php/i \$CFG->routerconfigured = true;" \
        "$MOODLE_DIR/config.php"

    # config.php té la contrasenya de la base de dades: només lectura i només per a Apache
    chown root:root "$MOODLE_DIR"
    chown root:www-data "$MOODLE_DIR/config.php"
    chmod 640 "$MOODLE_DIR/config.php"
else
    # Moodle ja hi era: aplica els canvis de versió del tema o dels connectors
    chown root:www-data "$MOODLE_DIR/config.php"
    chmod 640 "$MOODLE_DIR/config.php"
    sudo -u www-data php "$MOODLE_DIR/admin/cli/upgrade.php" --non-interactive
fi

# --- 7. Activa el tema del centre ---
sudo -u www-data php "$MOODLE_DIR/admin/cli/cfg.php" --name=theme --set=elmeucentre
sudo -u www-data php "$MOODLE_DIR/admin/cli/purge_caches.php"

# --- 8. Cron de Moodle, cada minut ---
echo "* * * * * www-data /usr/bin/php $MOODLE_DIR/admin/cli/cron.php > /dev/null" \
    > /etc/cron.d/moodle
chmod 644 /etc/cron.d/moodle

# --- 9. Comprovació: la pàgina d'entrada ha de respondre sense errors ---
curl -fsS -o /dev/null "https://$DOMINI/login/index.php"
echo "Fet: https://$DOMINI"
