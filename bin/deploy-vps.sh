#!/usr/bin/env bash
# Pasang LinuxLab di VPS Ubuntu 24.04 (Azure VM) dalam satu perintah.
#
# Pemakaian (dari laptop, di root repo ini):
#   bash bin/deploy-vps.sh
#
# Nilai bisa juga diberikan lewat environment agar tidak ditanya:
#   VM_HOST=1.2.3.4 DOMAIN=lab.contoh.com LE_EMAIL=me@contoh.com \
#   ADMIN_EMAIL=admin@contoh.com ADMIN_PASSWORD=rahasia123 bash bin/deploy-vps.sh
#
# DRY_RUN=1 hanya menyusun script remote ke /tmp untuk diperiksa, tidak menyentuh server.
set -euo pipefail

say()  { printf '\n\033[1;36m== %s\033[0m\n' "$*"; }
warn() { printf '\033[1;33m!  %s\033[0m\n' "$*"; }
die()  { printf '\033[1;31m✗  %s\033[0m\n' "$*" >&2; exit 1; }

ask() {
    local label=$1 default=${2:-} value
    read -r -p "$label${default:+ [$default]}: " value
    printf '%s' "${value:-$default}"
}

ask_secret() {
    local label=$1 value
    read -r -s -p "$label: " value
    printf '\n' >&2
    printf '%s' "$value"
}

VM_HOST=${VM_HOST:-};       [[ -n $VM_HOST ]]       || VM_HOST=$(ask "IP publik VM")
VM_USER=${VM_USER:-azureuser}
DOMAIN=${DOMAIN:-};         [[ -n $DOMAIN ]]         || DOMAIN=$(ask "Domain (mis. linuxlab.contoh.com)")
LE_EMAIL=${LE_EMAIL:-};     [[ -n $LE_EMAIL ]]       || LE_EMAIL=$(ask "Email Let's Encrypt")
ADMIN_EMAIL=${ADMIN_EMAIL:-}; [[ -n $ADMIN_EMAIL ]] || ADMIN_EMAIL=$(ask "Email akun admin")
ADMIN_PASSWORD=${ADMIN_PASSWORD:-}; [[ -n $ADMIN_PASSWORD ]] || ADMIN_PASSWORD=$(ask_secret "Password akun admin (min. 8 karakter)")

[[ $DOMAIN =~ ^[A-Za-z0-9]([A-Za-z0-9.-]*[A-Za-z0-9])?\.[A-Za-z]{2,}$ ]] || die "Domain tidak valid."
[[ $LE_EMAIL == *@*.* ]]    || die "Email Let's Encrypt tidak valid."
[[ $ADMIN_EMAIL == *@*.* ]] || die "Email admin tidak valid."
(( ${#ADMIN_PASSWORD} >= 8 )) || die "Password admin minimal 8 karakter."

DB_PASSWORD=$(openssl rand -hex 16)
GATEWAY_SECRET=$(openssl rand -hex 32)

say "Rencana pemasangan"
cat <<EOF
  Server      : $VM_USER@$VM_HOST (Ubuntu 24.04)
  Domain      : https://$DOMAIN
  Kode        : https://github.com/MasApis/linuxlab.git (main)
  Akun admin  : $ADMIN_EMAIL
  Durasi      : sekitar 10-15 menit
EOF

if [ "${DRY_RUN:-0}" != "1" ]; then
    read -r -p "Lanjut? [y/N]: " ok
    [[ ${ok,,} == y* ]] || die "Dibatalkan."
fi

TMP_SCRIPT=$(mktemp)
trap 'rm -f "$TMP_SCRIPT"' EXIT

{
    printf '#!/usr/bin/env bash\nset -euo pipefail\n\n'
    printf 'APP_USER=%q\n'      "$VM_USER"
    printf 'APP_DIR=%q\n'       "/var/www/linuxlab"
    printf 'DOMAIN=%q\n'        "$DOMAIN"
    printf 'LE_EMAIL=%q\n'      "$LE_EMAIL"
    printf 'ADMIN_EMAIL=%q\n'   "$ADMIN_EMAIL"
    printf 'ADMIN_PASSWORD=%q\n' "$ADMIN_PASSWORD"
    printf 'DB_PASSWORD=%q\n'   "$DB_PASSWORD"
    printf 'GATEWAY_SECRET=%q\n' "$GATEWAY_SECRET"
    printf 'REPO_URL=%q\n'      "https://github.com/MasApis/linuxlab.git"
    printf 'BRANCH=%q\n'        "main"
    cat <<'REMOTE'

say()  { printf '\n\033[1;32m==> %s\033[0m\n' "$*"; }
warn() { printf '\033[1;33m!   %s\033[0m\n' "$*"; }
as_app() { sudo -u "$APP_USER" -- bash -c "cd '$APP_DIR' && $*"; }
as_www() { sudo -u www-data -- bash -c "cd '$APP_DIR' && $*"; }

[ "$(id -u)" -eq 0 ] || { echo "Jalankan lewat sudo."; exit 1; }
export DEBIAN_FRONTEND=noninteractive NEEDRESTART_MODE=a

MEM_MB=$(awk '/MemTotal/ {print int($2/1024)}' /proc/meminfo)
if [ "$MEM_MB" -lt 3000 ]; then
    echo "RAM terdeteksi ${MEM_MB} MB. Perbesar VM ke minimal 4 GB dulu (di Azure: Stop -> Size -> Start),"
    echo "lalu jalankan script ini lagi. MySQL + container terminal akan kehabisan memori di 1 GB."
    exit 1
fi

say "1/16  Memasang paket sistem"
apt-get update -qq
apt-get -y -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold upgrade
apt-get install -y nginx git curl unzip ca-certificates util-linux openssl dnsutils \
    mysql-server docker.io certbot python3-certbot-nginx software-properties-common
# Ubuntu 24.04 hanya punya PHP 8.3; dependensi (pest) butuh 8.4, jadi ambil dari PPA ondrej.
add-apt-repository -y ppa:ondrej/php
apt-get update -qq
apt-get install -y php8.4-fpm php8.4-cli php8.4-mysql php8.4-mbstring php8.4-xml php8.4-curl \
    php8.4-zip php8.4-gd php8.4-intl php8.4-bcmath
update-alternatives --set php /usr/bin/php8.4

say "2/16  Node.js 22 & Composer"
curl -fsSL https://deb.nodesource.com/setup_22.x | bash -
apt-get install -y nodejs
PHP_BIN=$(command -v php8.4)
command -v php >/dev/null || ln -sf "$PHP_BIN" /usr/local/bin/php
curl -fsSL https://getcomposer.org/installer -o /tmp/composer-setup.php
"$PHP_BIN" /tmp/composer-setup.php --install-dir=/usr/local/bin --filename=composer --quiet
rm -f /tmp/composer-setup.php

say "3/16  Docker & izin web server"
systemctl enable --now docker
usermod -aG docker www-data
systemctl enable --now php8.4-fpm
systemctl restart php8.4-fpm

say "4/16  Mengambil kode LinuxLab"
mkdir -p /var/www
if [ -d "$APP_DIR/.git" ]; then
    sudo -u "$APP_USER" git -C "$APP_DIR" fetch --quiet origin "$BRANCH"
    sudo -u "$APP_USER" git -C "$APP_DIR" checkout --quiet "$BRANCH"
    sudo -u "$APP_USER" git -C "$APP_DIR" pull --quiet --ff-only origin "$BRANCH"
else
    install -d -o "$APP_USER" -g "$APP_USER" "$APP_DIR"
    sudo -u "$APP_USER" git clone --quiet --branch "$BRANCH" "$REPO_URL" "$APP_DIR"
fi

FRESH=0
if [ ! -f "$APP_DIR/.env" ]; then
    FRESH=1
fi

say "5/16  Menulis konfigurasi .env"
# Escape nilai agar aman di dalam tanda kutip ganda .env (phpdotenv).
env_escape() { printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' -e 's/\$/\\$/g'; }
ADMIN_EMAIL_ENV=$(env_escape "$ADMIN_EMAIL")
ADMIN_PASSWORD_ENV=$(env_escape "$ADMIN_PASSWORD")

if [ "$FRESH" = "1" ]; then
    cat > "$APP_DIR/.env" <<EOF
APP_NAME=LinuxLab
APP_ENV=production
APP_KEY=
APP_DEBUG=false
APP_URL=https://$DOMAIN

APP_LOCALE=id
APP_FALLBACK_LOCALE=en
APP_FAKER_LOCALE=id_ID

APP_MAINTENANCE_DRIVER=file
BCRYPT_ROUNDS=12

LOG_CHANNEL=stack
LOG_STACK=single
LOG_DEPRECATIONS_CHANNEL=null
LOG_LEVEL=warning

DB_CONNECTION=mysql
DB_HOST=127.0.0.1
DB_PORT=3306
DB_DATABASE=linuxlab
DB_USERNAME=linuxlab_user
DB_PASSWORD=$DB_PASSWORD

SESSION_DRIVER=database
SESSION_LIFETIME=120
SESSION_ENCRYPT=false
SESSION_PATH=/
SESSION_DOMAIN=null
SESSION_SECURE_COOKIE=false

BROADCAST_CONNECTION=log
FILESYSTEM_DISK=local
QUEUE_CONNECTION=database
CACHE_STORE=database

MAIL_MAILER=log
MAIL_FROM_ADDRESS="hello@linuxlab.local"
MAIL_FROM_NAME="\${APP_NAME}"

TERMINAL_IMAGE=linuxlab-terminal:latest
TERMINAL_CPU_LIMIT=0.5
TERMINAL_MEMORY_LIMIT=256m
TERMINAL_SESSION_TTL=30
TERMINAL_MAX_SESSIONS=5
TERMINAL_WS_PORT=3001
TERMINAL_GATEWAY_SECRET=$GATEWAY_SECRET

CERTIFICATE_SIGNATORY_NAME="Tim LinuxLab"
CERTIFICATE_SIGNATORY_TITLE="Laboratorium Komputer"

ADMIN_NAME="Administrator LinuxLab"
ADMIN_USERNAME=admin
ADMIN_EMAIL="$ADMIN_EMAIL_ENV"
ADMIN_PASSWORD="$ADMIN_PASSWORD_ENV"
EOF
else
    echo "    .env sudah ada, tidak ditimpa."
fi
chown "$APP_USER":www-data "$APP_DIR/.env"
chmod 640 "$APP_DIR/.env"

say "6/16  Memasang dependensi PHP"
as_app "$PHP_BIN /usr/local/bin/composer install --no-dev --optimize-autoloader --no-interaction --prefer-dist"

say "7/16  Membuat APP_KEY"
if ! grep -q '^APP_KEY=base64:' "$APP_DIR/.env"; then
    as_app "$PHP_BIN artisan key:generate --force"
fi

say "8/16  Build frontend (Vue + TypeScript)"
as_app "npm ci --no-audit --no-fund"
as_app "npm run build"

say "9/16  Build image container terminal"
docker build -t linuxlab-terminal:latest "$APP_DIR/docker/terminal"

say "10/16 Menyiapkan database MySQL"
systemctl enable --now mysql
if [ "$FRESH" = "1" ]; then
    mysql -e "CREATE DATABASE IF NOT EXISTS linuxlab CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;"
    for H in localhost 127.0.0.1; do
        mysql -e "CREATE USER IF NOT EXISTS 'linuxlab_user'@'$H' IDENTIFIED BY '$DB_PASSWORD';"
        mysql -e "ALTER USER 'linuxlab_user'@'$H' IDENTIFIED BY '$DB_PASSWORD';"
        mysql -e "GRANT ALL PRIVILEGES ON linuxlab.* TO 'linuxlab_user'@'$H';"
    done
    mysql -e "FLUSH PRIVILEGES;"
else
    echo "    Database dibiarkan (instalasi lama)."
fi

say "11/16 Mengatur izin folder tulis"
mkdir -p "$APP_DIR/storage/framework/sessions" "$APP_DIR/storage/framework/views" \
    "$APP_DIR/storage/framework/cache" "$APP_DIR/storage/logs" "$APP_DIR/bootstrap/cache"
chgrp -R www-data "$APP_DIR/storage" "$APP_DIR/bootstrap/cache"
chmod -R ug+rwX "$APP_DIR/storage" "$APP_DIR/bootstrap/cache"

say "12/16 Migrasi database"
if [ "$FRESH" = "1" ]; then
    as_www "$PHP_BIN artisan migrate --force --seed"
else
    as_www "$PHP_BIN artisan migrate --force"
fi

say "13/16 Menjalankan gateway WebSocket (systemd)"
cat > /etc/systemd/system/linuxlab-gateway.service <<'UNIT'
[Unit]
Description=LinuxLab Terminal WebSocket Gateway
After=network.target docker.service
Requires=docker.service

[Service]
Type=simple
User=www-data
Group=www-data
WorkingDirectory=/var/www/linuxlab
Environment=NODE_ENV=production
Environment=TERMINAL_WS_HOST=127.0.0.1
Environment=APP_INTERNAL_URL=http://127.0.0.1:8080
ExecStart=/usr/bin/node /var/www/linuxlab/bin/terminal-gateway.mjs
Restart=always
RestartSec=5
NoNewPrivileges=true

[Install]
WantedBy=multi-user.target
UNIT
systemctl daemon-reload
systemctl enable --now linuxlab-gateway
systemctl restart linuxlab-gateway

say "14/16 Konfigurasi Nginx"
cat > /etc/nginx/sites-available/linuxlab <<'NGINX'
server {
    listen 80;
    listen [::]:80;
    server_name __DOMAIN__ www.__DOMAIN__;
    root /var/www/linuxlab/public;
    index index.php;
    charset utf-8;
    client_max_body_size 12m;

    add_header X-Frame-Options "SAMEORIGIN";
    add_header X-Content-Type-Options "nosniff";

    location / {
        try_files $uri $uri/ /index.php?$query_string;
    }

    location = /favicon.ico { access_log off; log_not_found off; }
    location = /robots.txt  { access_log off; log_not_found off; }

    error_page 404 /index.php;

    location ~ \.php$ {
        fastcgi_pass unix:/run/php/php8.4-fpm.sock;
        fastcgi_param SCRIPT_FILENAME $realpath_root$fastcgi_script_name;
        fastcgi_param HTTPS $https if_not_empty;
        include fastcgi_params;
        fastcgi_hide_header X-Powered-By;
    }

    # Terminal: browser -> Nginx 443 -> gateway 127.0.0.1:3001
    location /ws/terminal {
        access_log off;
        proxy_pass http://127.0.0.1:3001;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host $host;
        proxy_read_timeout 3600s;
        proxy_send_timeout 3600s;
    }

    location ~ /\.(?!well-known).* {
        deny all;
    }
}

# Hanya untuk gateway memanggil /internal/terminal/verify dari mesin sendiri.
server {
    listen 127.0.0.1:8080;
    root /var/www/linuxlab/public;
    index index.php;

    location / {
        try_files $uri /index.php?$query_string;
    }

    location ~ \.php$ {
        fastcgi_pass unix:/run/php/php8.4-fpm.sock;
        fastcgi_param SCRIPT_FILENAME $realpath_root$fastcgi_script_name;
        include fastcgi_params;
    }
}
NGINX
sed -i "s/__DOMAIN__/$DOMAIN/g" /etc/nginx/sites-available/linuxlab
ln -sf /etc/nginx/sites-available/linuxlab /etc/nginx/sites-enabled/linuxlab
rm -f /etc/nginx/sites-enabled/default
nginx -t
systemctl reload nginx

say "15/16 Menjadwalkan pembersih sesi terminal"
cat > /etc/cron.d/linuxlab <<CRON
# Pembersih container terminal kedaluwarsa (jadwal Laravel)
* * * * * www-data cd /var/www/linuxlab && /usr/bin/php8.4 artisan schedule:run >/dev/null 2>&1
CRON
chmod 644 /etc/cron.d/linuxlab
systemctl enable --now cron

say "16/16 Memasang SSL (Let's Encrypt)"
RESOLVED=$(dig +short "$DOMAIN" A | tail -n1 || true)
PUBLIC_IP=$(curl -4 -fsS --max-time 8 https://api.ipify.org || true)
if [ -d "/etc/letsencrypt/live/$DOMAIN" ]; then
    echo "    Sertifikat sudah ada."
elif [ -n "$RESOLVED" ] && [ "$RESOLVED" = "$PUBLIC_IP" ]; then
    DOMAIN_ARGS=(-d "$DOMAIN")
    if [ -n "$(dig +short "www.$DOMAIN" A | tail -n1)" ]; then
        DOMAIN_ARGS+=(-d "www.$DOMAIN")
    fi
    certbot --nginx "${DOMAIN_ARGS[@]}" --non-interactive --agree-tos --redirect -m "$LE_EMAIL" \
        || warn "Certbot gagal; situs tetap berjalan lewat HTTP."
else
    warn "DNS $DOMAIN -> '${RESOLVED:-kosong}', IP server '${PUBLIC_IP:-tidak diketahui}'. SSL dilewati."
fi

if [ -d "/etc/letsencrypt/live/$DOMAIN" ]; then
    SCHEME=https
    sed -i 's/^SESSION_SECURE_COOKIE=.*/SESSION_SECURE_COOKIE=true/' "$APP_DIR/.env"
else
    SCHEME=http
    sed -i 's/^SESSION_SECURE_COOKIE=.*/SESSION_SECURE_COOKIE=false/' "$APP_DIR/.env"
fi

as_www "$PHP_BIN artisan optimize:clear"
as_www "$PHP_BIN artisan config:cache"
as_www "$PHP_BIN artisan view:cache"

echo
echo "=================================================="
echo " Selesai."
echo "   Buka        : $SCHEME://$DOMAIN"
echo "   Login admin : $ADMIN_EMAIL"
echo "   Cek status  : systemctl status linuxlab-gateway nginx php8.4-fpm mysql docker"
echo "   Log aplikasi: tail -f $APP_DIR/storage/logs/laravel.log"
echo "=================================================="
REMOTE
} > "$TMP_SCRIPT"

if [ "${DRY_RUN:-0}" = "1" ]; then
    cp "$TMP_SCRIPT" /tmp/linuxlab-remote-preview.sh
    chmod 600 /tmp/linuxlab-remote-preview.sh
    printf 'Script remote ditulis ke /tmp/linuxlab-remote-preview.sh\n'
    exit 0
fi

say "Menghubungi $VM_USER@$VM_HOST"
ssh -t -o StrictHostKeyChecking=accept-new -o ConnectTimeout=15 \
    "$VM_USER@$VM_HOST" 'sudo bash -s' < "$TMP_SCRIPT"
