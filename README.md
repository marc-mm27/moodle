# RA7 Pràctica: Implantació i personalització de Moodle

| | |
|---|---|
| **Mòdul** | M09 Implantació d'aplicacions web |
| **Cicle** | CFGS ASIX, Vedruna Escorial Vic |
| **Autor** | Marc Montero Malagón |
| **Data** | 19/12/2026 |

## Índex

1. [Resum](#1-resum)
2. [Canvi de plataforma: d'AWS a una màquina virtual local](#2-canvi-de-plataforma-daws-a-una-màquina-virtual-local)
3. [Estructura del repositori](#3-estructura-del-repositori)
4. [Activitat 1: el servidor](#4-activitat-1-el-servidor)
5. [Activitat 2: el desplegament automatitzat](#5-activitat-2-el-desplegament-automatitzat)
6. [Activitat 3: la personalització](#6-activitat-3-la-personalització)
7. [Activitat 4: neteja](#7-activitat-4-neteja)
8. [Problemes trobats i solucions](#8-problemes-trobats-i-solucions)
9. [Valoració personal](#9-valoració-personal)
10. [Temps dedicat](#10-temps-dedicat)

## 1. Resum

Es va instal·lar Moodle 5.3.2 en una màquina virtual Ubuntu 26.04 amb Apache, MariaDB 11.8 i PHP 8.3, servit per HTTPS al domini `moodle-marcmontero.test`. La instal·lació es va automatitzar amb tres scripts de Bash i es va comprovar repetint-la en una màquina neta. La personalització es va fer sense tocar cap fitxer del nucli, tal com demana la tasca: un tema fill de Boost, el connector Attendance i tres textos canviats.

| Què demana la pràctica | Com s'ha fet | Apartat |
|---|---|---|
| Servidor | Màquina virtual de VirtualBox amb Ubuntu Server 26.04 | 4 |
| Domini i HTTPS | Domini local `.test` i certificat autosignat | 5.3 |
| Instal·lació automàtica | `install_lamp.sh`, `setup_https_autosignat.sh` i `deploy_moodle.sh` | 5 |
| Prova des de zero | Instantània de la màquina neta i execució dels tres scripts | 5.7 |
| Personalització sense tocar el nucli | Tema `elmeucentre`, connector `mod_attendance` i textos a `ca_local` | 6 |

## 2. Canvi de plataforma: d'AWS a una màquina virtual local

L'enunciat proposa desplegar Moodle a AWS. En crear el compte, AWS va demanar una targeta de crèdit, i Azure for Students, l'alternativa provada, va respondre "You are not currently eligible for this offer" amb el correu del centre. Davant d'aquestes condicions, i tenint en compte que el comentari de la tasca permetia proposar una altra opció, la pràctica es va realitzar en una màquina virtual a l'ordinador personal.

| Què canvia respecte d'AWS | A AWS | En aquesta pràctica |
|---|---|---|
| Servidor | Instància EC2 | Màquina virtual de VirtualBox |
| Sistema | Ubuntu Server 24.04 | Ubuntu 26.04, la versió de què es disposava |
| IP fixa i domini | IP elàstica i DuckDNS | Domini local a `/etc/hosts` |
| Certificat | Let's Encrypt | Autosignat, perquè Let's Encrypt no pot arribar a una màquina local |

Els scripts, la configuració d'Apache, Moodle i la personalització són els mateixos que s'haurien aplicat a AWS. Només canvien el servidor, el domini i el tipus de certificat.

## 3. Estructura del repositori

```text
.
├── README.md
├── captures/                        # imatges d'aquest document
├── conf/
│   └── moodle.conf                  # plantilla de l'host virtual d'Apache
├── scripts/
│   ├── .env.example                 # les variables, amb valors d'exemple
│   ├── install_lamp.sh              # Apache, MariaDB i PHP 8.3
│   ├── setup_https_autosignat.sh    # domini local i certificat
│   └── deploy_moodle.sh             # Moodle, base de dades, tema i cron
└── theme/
    └── elmeucentre/                 # el tema fill de Boost
```

El fitxer `.env` conté contrasenyes i no es va pujar al repositori: és al `.gitignore`.

## 4. Activitat 1: el servidor

| Opció | Valor |
|---|---|
| Programa | Oracle VirtualBox |
| Sistema | Ubuntu 26.04.1 LTS |
| Memòria | 3,3 GB |
| Disc | 25 GB (el volum lògic es va ampliar d'11,5 a 23 GB amb `lvextend -r`) |
| Xarxa | Adaptador 1: només amfitrió (192.168.56.112). Adaptador 2: NAT, per a internet |

![Màquina virtual](captures/01-maquina-virtual.jpg)

Figura 1: la màquina virtual a VirtualBox, amb la instantània "Instantánea 1" i els dos adaptadors de xarxa.

## 5. Activitat 2: el desplegament automatitzat

### 5.1. Execució

```bash
cd ~/ra7-implantacio-moodle/scripts
cp .env.example .env
nano .env
chmod 600 .env
sudo ./install_lamp.sh
sudo ./setup_https_autosignat.sh
sudo ./deploy_moodle.sh
```

| Script | Què fa |
|---|---|
| [`install_lamp.sh`](scripts/install_lamp.sh) | Instal·la Apache, MariaDB i PHP 8.3 amb les extensions de Moodle. Posa `max_input_vars = 5000` als dos `php.ini` i desactiva `pcre.jit` al d'Apache |
| [`setup_https_autosignat.sh`](scripts/setup_https_autosignat.sh) | Afegeix el domini a `/etc/hosts`, crea el certificat i fa que el servidor hi confiï |
| [`deploy_moodle.sh`](scripts/deploy_moodle.sh) | Baixa Moodle 5.3, copia el tema, crea `moodledata` i la base de dades, configura Apache, instal·la Moodle per consola, activa el tema, programa el cron i comprova que la pàgina d'entrada respon |

### 5.2. Apache, MariaDB i PHP

**PHP 8.3 en lloc de 8.5.** Ubuntu 26.04 porta PHP 8.5, que no és a la llista de versions de Moodle 5.3 (8.3 i 8.4). Per complir el requisit de la tasca, PHP 8.3 es va instal·lar des de `packages.sury.org`, el repositori del mantenidor dels paquets PHP d'Ubuntu.

**MariaDB.** Moodle 5.3 demana com a mínim MariaDB 11.4. Ubuntu 26.04 porta la 11.8, i per això no va caldre cap repositori addicional.

### 5.3. HTTPS

Com que Let's Encrypt no pot validar una màquina que no és accessible des d'internet, es va crear un certificat autosignat per a `moodle-marcmontero.test`, vàlid un any. El servidor el va afegir als seus certificats de confiança, perquè Moodle es fa peticions a si mateix per comprovar el router. El navegador avisa que el certificat no és d'una autoritat reconeguda, que és el comportament esperat amb aquest tipus de certificat.

![Avís del certificat](captures/03-avis-certificat.jpg)

Figura 2: l'avís de Firefox per al certificat autosignat.

### 5.4. L'host virtual d'Apache

```apache
DocumentRoot /var/www/moodle/public

<Directory /var/www/moodle/public>
    Options -Indexes +FollowSymLinks
    AllowOverride None
    Require all granted
    DirectoryIndex index.php
    FallbackResource /r.php
</Directory>

ErrorDocument 404 /r.php
```

- **`DocumentRoot` a `public/`:** `config.php` i `admin/cli` queden fora de la web.
- **`FallbackResource /r.php`:** envia al router de Moodle les adreces que no corresponen a cap fitxer.
- **`ErrorDocument 404 /r.php`:** cobreix les adreces que acaben en `.php` i no existeixen, que `FallbackResource` no atén.

El port 80 es va configurar perquè redirigeixi a HTTPS. El fitxer complet és a [`conf/moodle.conf`](conf/moodle.conf).

### 5.5. El cron

```text
* * * * * www-data /usr/bin/php /var/www/moodle/admin/cli/cron.php > /dev/null
```

Es va programar perquè s'executi cada minut com a `www-data`. Envia notificacions i fa la neteja i les altres tasques programades.

### 5.6. Resultat

![Versions i desplegament](captures/02-versions-i-desplegament.jpg)

Figura 3: versions instal·lades, final de `deploy_moodle.sh`, comprovacions de Moodle correctes, cron i permisos de `moodledata` i `config.php`.

![Entorn](captures/04-entorn.jpg)

Figura 4: *Administració del lloc → Servidor → Entorn*, amb totes les comprovacions correctes.

### 5.7. Prova des de zero

Com que la pràctica es va fer en local, la prova des de zero es va fer amb una instantània de VirtualBox en lloc d'una instància nova:

1. Amb la màquina acabada d'instal·lar i el projecte copiat, es va fer una instantània ("Instantánea 1").
2. La primera instal·lació va donar error 500 (apartat 8), i es van corregir els scripts.
3. Es va restaurar la instantània i es van executar els tres scripts seguits, sense cap pas manual.
4. Després de reiniciar la màquina, Apache i MariaDB es van engegar sols i la pàgina d'entrada va respondre amb el codi 200.

## 6. Activitat 3: la personalització

Per a la personalització es va inventar un centre, l'**Institut Riu Blau**. Colors: blau `#0b5a7a` (principal) i taronja `#f2a541` (accent).

### 6.1. L'estructura de directoris

| Element | Per a què serveix |
|---|---|
| `public/` | L'única carpeta que publica Apache. Conté les pàgines, els temes i els connectors |
| `config.php` | Configuració de la instal·lació: base de dades, adreça del lloc i ruta de `moodledata`. És fora de `public/` perquè conté la contrasenya de la base de dades, i té permisos `640` (només lectura per a Apache) |
| `moodledata` (`/var/moodledata`) | Dades que genera Moodle: fitxers pujats, sessions, memòria cau, idiomes i textos personalitzats. No conté codi |
| `admin/cli` | Scripts d'administració per consola: `install.php`, `upgrade.php`, `cron.php`, `purge_caches.php` |
| `public/theme` | Els temes. `boost` és el del nucli i `elmeucentre` és el tema fill |
| Carpeta d'un connector | Cada connector té la seva, segons el tipus: `public/mod/` (activitats), `public/blocks/` (blocs). Com a mínim hi ha `version.php` i `lang/en/` |

**Què passaria si moodledata fos dins de public/?** Apache la publicaria. Qualsevol persona que endevinés una adreça podria baixar treballs d'alumnes o fitxers de sessió sense iniciar sessió, perquè la petició no passaria pel control de permisos de Moodle. A més, si algú hi pugés un fitxer PHP, el servidor el podria executar.

### 6.2. El tema fill

```text
theme/elmeucentre/
├── version.php                          # versió i Moodle mínim
├── config.php                           # pare (boost) i estils
├── lib.php                              # funcions que carreguen el SCSS
├── classes/output/core_renderer.php     # posa el logo del centre
├── lang/ca i lang/en                    # nom, adreça i correu del centre
├── pix/logo.svg                         # el logo
├── scss/pre.scss                        # els colors
├── scss/elmeucentre.scss                # les regles d'estil pròpies
└── templates/theme_boost/footer.mustache   # el peu de pàgina sobreescrit
```

| Element demanat | Com s'ha fet | On es veu |
|---|---|---|
| Logo | `pix/logo.svg` i `core_renderer.php` | Barra superior i pàgina d'entrada |
| Color del centre | `$primary: #0b5a7a` a `scss/pre.scss` | Botons, enllaços i títols |
| Regla 1 | Línia taronja sota la barra superior | Totes les pàgines |
| Regla 2 | Títol de la pàgina amb el color del centre | "Tauler", "Curs de prova", "Entorn" |
| Regla 3 | Botons principals arrodonits i en negreta | "Entra a l'aula" |
| Regla 4 | Targetes dels cursos amb vora superior blava | Tauler |
| Regla 5 i plantilla Mustache | Peu de pàgina amb nom, adreça i correu del centre | Totes les pàgines amb peu |

La plantilla és a `templates/theme_boost/` perquè l'original és del component `theme_boost`. Moodle busca primer la còpia al tema actiu i, si no la troba, fa servir la de Boost.

La regla 2 també inclou `.course-content .sectionname`, però es va comprovar que a Moodle 5.3 els títols de secció fan servir una altra classe i no agafen el color.

![Pàgina d'entrada](captures/05-entrada-tema.jpg)

Figura 5: pàgina d'entrada amb el logo, el color i el botó amb el text canviat.

![Tauler del professor](captures/06-tauler-professor.jpg)

Figura 6: tauler amb la línia taronja, el títol blau, la targeta del curs i el peu de pàgina del centre.

### 6.3. El connector

| Dada | Valor |
|---|---|
| Nom | Attendance (`mod_attendance`), control d'assistència |
| Versió | 2026111201, per a Moodle 5.3 (`$plugin->supported = [503, 503]`) |
| Per què es va triar | És una activitat d'ús diari en un centre educatiu, té versió per a Moodle 5.3 i permet comprovar la personalització amb els dos rols: el professor passa llista i l'alumne consulta la seva assistència |

```bash
cd /var/www/moodle
git clone --depth 1 --branch MOODLE_503_STABLE \
    https://github.com/danmarsden/moodle-mod_attendance.git public/mod/attendance
sudo -u www-data php admin/cli/upgrade.php --non-interactive
```

Al curs de prova es va afegir l'activitat "Assistència" amb una sessió el 21/12/2026. El professor hi va passar llista i l'alumna va poder consultar el seu registre.

![Curs del professor](captures/07-curs-professor.jpg)

Figura 7: el curs de prova amb l'activitat d'assistència.

![Sessions](captures/08-assistencia-sessions.jpg)

Figura 8: la sessió de prova vista pel professor.

![Passar llista](captures/09-assistencia-passar-llista.jpg)

Figura 9: el professor ha passat llista i l'assistència s'ha desat.

### 6.4. Els textos

Els textos personalitzats es van desar a `moodledata/lang/ca_local/moodle.php`, el mateix fitxer que fa servir *Administració del lloc → General → Idioma → Personalització de l'idioma*. Així no es toca el codi de Moodle.

| Identificador | Text original | Text nou |
|---|---|---|
| `login` | Inicia la sessió | Entra a l'aula |
| `myhome` | Tauler | El meu espai |
| `participants` | Participants | Companys i professorat |

![Textos](captures/10-textos-personalitzats.jpg)

Figura 10: els textos originals de `myhome` i el fitxer `ca_local` amb els tres textos nous.

### 6.5. Taula de personalitzacions

| Què he canviat | Per què | Fitxers o opcions | Com ho he comprovat |
|---|---|---|---|
| Logo | Identitat del centre | `pix/logo.svg`, `classes/output/core_renderer.php` | Figures 5 i 6 |
| Color principal | Identitat del centre | `scss/pre.scss` | Botons i títols blaus, figures 5 i 6 |
| Regles SCSS 1 a 4 | Reforçar els colors del centre | `scss/elmeucentre.scss` | Figura 6 |
| Peu de pàgina | Mostrar el nom, l'adreça i el contacte | `templates/theme_boost/footer.mustache`, `lang/`, regla 5 | Figures 6, 7 i 13 |
| Connector Attendance | Controlar l'assistència al curs | `public/mod/attendance` | Figures 8, 9 i 13 |
| Tres textos | Llenguatge més proper | `moodledata/lang/ca_local/moodle.php` | Figures 5, 11 i 12 |

### 6.6. Verificació

Es va comprovar després de buidar la memòria cau (`purge_caches.php`):

| Comprovació | Professor (`professor`) | Alumna (`alumne`) |
|---|---|---|
| Logo, colors i peu de pàgina | Sí (figures 6 i 7) | Sí (figures 11 i 12) |
| Connector | Passa llista (figura 9) | Veu "Present", 100 % (figura 13) |
| Textos canviats | "Companys i professorat" (figura 7) | "El meu espai" i "Companys i professorat" (figures 11 i 12) |

![Tauler de l'alumna](captures/11-tauler-alumna.jpg)

Figura 11: tauler de l'alumna amb el text "El meu espai".

![Curs de l'alumna](captures/12-curs-alumna.jpg)

Figura 12: el curs vist per l'alumna, amb "Companys i professorat".

![Assistència de l'alumna](captures/13-assistencia-alumna.jpg)

Figura 13: l'alumna veu la seva assistència.

## 7. Activitat 4: neteja

Com que la pràctica es va realitzar en una màquina virtual local, no hi ha recursos al núvol que generin costos, i la neteja que a AWS s'hauria fet recurs per recurs aquí es redueix a esborrar la màquina. Es farà un cop la pràctica estigui avaluada, perquè fins llavors el Moodle s'ha de poder revisar:

1. Aturar la màquina virtual.
2. A VirtualBox, fer clic dret a la màquina i triar *Eliminar → Eliminar todos los archivos*. Això esborra el disc i les instantànies.
3. Comprovar que la carpeta de la màquina ja no és a `VirtualBox VMs`.

## 8. Problemes trobats i solucions

| Problema | Causa | Solució |
|---|---|---|
| AWS va demanar una targeta de crèdit | Requisit del registre del compte | Es va provar Azure for Students |
| Azure for Students: "You are not currently eligible for this offer" | No accepta el correu del centre | Es va fer la pràctica en una màquina virtual local |
| Ubuntu 26.04 porta PHP 8.5 | Moodle 5.3 només admet PHP 8.3 i 8.4 | Es va instal·lar PHP 8.3 des de `packages.sury.org` |
| Disc de 12 GB gairebé ple | L'instal·lador d'Ubuntu només fa servir la meitat del volum LVM | Es va ampliar amb `lvextend -r -l +100%FREE` |
| Error 500 a tot el Moodle: "Can not create directory: /var/moodledata/sessions" | A Ubuntu 26.04, systemd no deixa que Apache creï carpetes amb el bit setgid, i Moodle les crea amb `2777` | Es va instal·lar Moodle amb `--chmod=770` |
| Avís "Allocation of JIT memory failed" al registre d'Apache | La mateixa protecció de systemd no deixa fer servir el JIT de PCRE | Es va posar `pcre.jit = 0` al `php.ini` d'Apache |
| El router fallava amb les adreces acabades en `.php` | `FallbackResource` no les atén | Es va afegir `ErrorDocument 404 /r.php` |
| "Els meus cursos" no es veia enlloc | A Moodle 5.3 aquesta pàgina redirigeix al Tauler | Es va canviar el text del Tauler (`myhome`) |

## 9. Valoració personal

- **Què va costar més:** trobar una plataforma on fer la pràctica. AWS demanava targeta i Azure no acceptava el correu del centre, i això va obligar a replantejar l'activitat 1. També va costar trobar la causa de l'error 500, perquè els permisos de les carpetes eren correctes i el problema era la protecció que Ubuntu 26.04 aplica al servei d'Apache.
- **Què es va aprendre:** a automatitzar una instal·lació completa amb scripts que es poden tornar a executar, a separar la carpeta publicada (`public/`) de la configuració i de les dades, i a personalitzar Moodle sense tocar el nucli amb un tema fill, un connector i la personalització de l'idioma.
- **Què es milloraria:** fer el desplegament en un servidor accessible des d'internet amb un certificat de Let's Encrypt, tal com proposa la tasca, i corregir la regla d'estil dels títols de secció perquè funcioni amb Moodle 5.3.

## 10. Temps dedicat

| Activitat | Hores |
|---|---|
| 1. El servidor (comptes d'AWS i Azure, màquina virtual) | 2 |
| 2. El desplegament automatitzat i la prova des de zero | 3 |
| 3. La personalització i les captures | 2,5 |
| Documentació | 2 |
| **Total** | **9,5** |
