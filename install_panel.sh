#!/bin/bash

# Usage: bash install_panel.sh panel.domain.com
DOMAIN=$1

if [ -z "$DOMAIN" ]; then
  echo "Usage: bash install_panel.sh panel.domain.com"
  exit 1
fi

# Update & install deps
apt update -y && apt upgrade -y
apt install -y curl wget sudo unzip gnupg mysql-server php php-cli php-mysql php-zip php-mbstring php-curl php-gd php-bcmath php-xml php-common php-fpm php-tokenizer php-mysqlnd php-mysql php-memcached php-redis php-imap php-intl php-soap nginx mariadb-server redis-server git

# Install Node.js & Composer
curl -sL https://deb.nodesource.com/setup_18.x | bash - && apt install -y nodejs
curl -sS https://getcomposer.org/installer | php && mv composer.phar /usr/local/bin/composer

# Add panel user
useradd -m -d /var/www/pterodactyl -s /bin/bash pterodactyl
cd /var/www/pterodactyl
sudo -u pterodactyl bash -c "curl -Lo panel.tar.gz https://github.com/pterodactyl/panel/releases/latest/download/panel.tar.gz && tar -xzvf panel.tar.gz && rm panel.tar.gz"

# Set permission
chown -R pterodactyl:pterodactyl /var/www/pterodactyl

# Install panel deps
cd /var/www/pterodactyl
sudo -u pterodactyl composer install --no-dev --optimize-autoloader
cp .env.example .env
php artisan key:generate --force

# Setup nginx (simple default)
cat > /etc/nginx/sites-available/pterodactyl <<EOF
server {
    listen 80;
    server_name $DOMAIN;

    root /var/www/pterodactyl/public;
    index index.php index.html index.htm;

    location / {
        try_files $uri $uri/ /index.php?$query_string;
    }

    location ~ \.(php)$ {
        include snippets/fastcgi-php.conf;
        fastcgi_pass unix:/run/php/php8.1-fpm.sock;
        fastcgi_param SCRIPT_FILENAME $document_root$fastcgi_script_name;
        include fastcgi_params;
    }
}
EOF

ln -s /etc/nginx/sites-available/pterodactyl /etc/nginx/sites-enabled/
systemctl restart nginx

# Database setup (default credentials, to be changed manually)
mysql -e "CREATE DATABASE panel;"
mysql -e "CREATE USER 'ptero'@'127.0.0.1' IDENTIFIED BY 'ptero_pw';"
mysql -e "GRANT ALL PRIVILEGES ON panel.* TO 'ptero'@'127.0.0.1';"
mysql -e "FLUSH PRIVILEGES;"

cd /var/www/pterodactyl
php artisan p:environment:setup --author="Admin" --url="http://$DOMAIN" --timezone="Asia/Jakarta" --cache=redis --session=redis --queue=redis --dbhost=127.0.0.1 --dbname=panel --dbuser=ptero --dbpass=ptero_pw --dbport=3306 --redishost=127.0.0.1 --redispass=null --redisport=6379
php artisan migrate --seed --force
php artisan p:user:make --email=admin@$DOMAIN --username=admin --name="Admin" --password="admin123" --admin=1

systemctl enable --now php8.1-fpm
systemctl enable --now redis-server

# Done
clear
ip=$(hostname -I | awk '{print $1}')
echo "✅ Panel berhasil diinstal: http://$DOMAIN (user: admin | pw: admin123)"
echo "Silakan ubah password dan amankan VPS Anda."
