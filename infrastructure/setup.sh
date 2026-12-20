#!/usr/bin/env bash
# Dedicated Ubuntu 24.04 lab VMs only. Run from the repository.
set -euo pipefail
cd "$(dirname "$0")/.."
[[ $EUID == 0 ]] || { echo "Gunakan sudo"; exit 1; }
case ${1:-} in
  db) last=20 ;;
  web) last=10 ;;
  monitor) last=30 ;;
  *) echo 'setup.sh db|web|monitor'; exit 1 ;;
esac
ip -4 -o addr | grep -F "192.168.56.$last/24" >/dev/null || { echo "Periksa IP host-only"; exit 1; }
export DEBIAN_FRONTEND=noninteractive
apt-get update
case $1 in
  db)
    apt-get install -y mysql-server
    printf '[mysqld]\nbind-address=192.168.56.20\n' >/etc/mysql/mysql.conf.d/zz-aman.cnf
    systemctl enable mysql
    systemctl restart mysql
    umask 077
    if [[ ! -s /root/aman-password ]]; then openssl rand -hex 24 >/root/aman-password; fi
    pw=$(cat /root/aman-password)
    [[ $pw =~ ^[a-f0-9]{48}$ ]]
    mysql <<SQL
CREATE DATABASE IF NOT EXISTS db_aman CHARACTER SET utf8mb4;
CREATE USER IF NOT EXISTS 'aman'@'192.168.56.10' IDENTIFIED BY '$pw';
GRANT SELECT, INSERT, UPDATE, CREATE, ALTER, INDEX, REFERENCES ON db_aman.* TO 'aman'@'192.168.56.10';
SQL
    echo 'Salin nilai /root/aman-password ke prompt instalasi web melalui konsol privat.'
    ;;
  web)
    apt-get install -y apache2 php-cli libapache2-mod-php php-mysql
    read -rsp "Password dari VM database: " pw
    echo
    [[ $pw =~ ^[a-f0-9]{48}$ ]]
    install -m 640 -g www-data /dev/null /etc/aman.env
    printf 'AMAN_HOST=192.168.56.20\nAMAN_USER=aman\nAMAN_PASSWORD=%s\n' "$pw" >/etc/aman.env
    set -a
    source /etc/aman.env
    set +a
    install -d /opt/aman/docs/erd
    cp -R amanProject server /opt/aman/
    cp docs/erd/aman_schema.sql /opt/aman/docs/erd/
    php /opt/aman/server/install.php
    install -m 600 /dev/null /etc/apache2/conf-available/aman-env.conf
    sed -E 's/^([^=]+)=(.*)$/SetEnv \1 \2/' /etc/aman.env >/etc/apache2/conf-available/aman-env.conf
    install -m 644 infrastructure/aman.conf /etc/apache2/sites-available/
    a2enmod env
    a2enconf aman-env
    a2dissite 000-default
    a2ensite aman
    apache2ctl configtest
    install -m 644 infrastructure/aman.service /etc/systemd/system/
    systemctl daemon-reload
    systemctl enable apache2 aman
    systemctl restart apache2 aman
    ;;
  monitor)
    apt-get install -y apache2 apache2-utils libapache2-mod-php nagios4 monitoring-plugins
    install -m 644 infrastructure/aman.cfg /etc/nagios4/conf.d/
    a2enmod cgi auth_digest authz_groupfile
    a2enconf nagios4-cgi
    htpasswd -B -c /etc/nagios4/aman.users nagiosadmin
    chown root:www-data /etc/nagios4/aman.users
    chmod 640 /etc/nagios4/aman.users
    cat >/etc/apache2/conf-available/zz-aman-auth.conf <<'EOF'
<LocationMatch "^/(nagios4|cgi-bin/nagios4)(/|$)">
    AuthType Basic
    AuthName "AMAN"
    AuthUserFile /etc/nagios4/aman.users
    <RequireAll>
        Require ip 127.0.0.1 192.168.56.0/24
        Require valid-user
    </RequireAll>
</LocationMatch>
EOF
    a2enconf zz-aman-auth
    nagios4 -v /etc/nagios4/nagios.cfg
    apache2ctl configtest
    systemctl enable apache2 nagios4
    systemctl restart apache2 nagios4
    ;;
esac

