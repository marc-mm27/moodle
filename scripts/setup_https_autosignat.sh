#!/bin/bash
# Crea un certificat autosignat per al domini local del .env.
# Let's Encrypt no pot validar una màquina virtual que no és accessible des d'internet.
# Ús: sudo ./setup_https_autosignat.sh

set -ex

cd "$(dirname "$0")"
set +x              # no mostrar les contrasenyes per pantalla
source .env
set -x

# --- 1. El domini local apunta al mateix servidor ---
if ! grep -qw "$DOMINI" /etc/hosts; then
    echo "127.0.0.1 $DOMINI" >> /etc/hosts
fi

# --- 2. Certificat i clau, vàlids durant un any ---
if [ ! -f "/etc/ssl/certs/$DOMINI.crt" ]; then
    openssl req -x509 -newkey rsa:2048 -nodes -days 365 \
        -subj "/CN=$DOMINI" -addext "subjectAltName=DNS:$DOMINI" \
        -keyout "/etc/ssl/private/$DOMINI.key" \
        -out "/etc/ssl/certs/$DOMINI.crt"
    chmod 600 "/etc/ssl/private/$DOMINI.key"
fi

# --- 3. El servidor confia en el seu propi certificat ---
# Moodle es fa peticions a si mateix per comprovar el router
cp "/etc/ssl/certs/$DOMINI.crt" "/usr/local/share/ca-certificates/$DOMINI.crt"
update-ca-certificates

# --- 4. Comprovació ---
openssl x509 -in "/etc/ssl/certs/$DOMINI.crt" -noout -subject -dates
