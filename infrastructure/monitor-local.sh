#!/usr/bin/env bash
# Nagios Core in unprivileged WSL. Windows loopback is reached through WSL interop.
set -euo pipefail
scripts=$(cd "$(dirname "$0")" && pwd)
base="$HOME/.cache/aman-nagios"
mkdir -p "$base"
cd "$base"
if [[ ! -x usr/sbin/nagios4 ]]; then
    apt-get download nagios4-core nagios4-common
    for pkg in nagios4-{core,common}_*.deb; do dpkg-deb -x "$pkg" .; done
fi
if [[ ! -x usr/lib/cgi-bin/nagios4/status.cgi || ! -f usr/share/javascript/jquery/jquery.min.js ]]; then
    apt-get download nagios4-cgi libjs-jquery
    for pkg in nagios4-cgi_*.deb libjs-jquery_*.deb; do dpkg-deb -x "$pkg" .; done
fi
cat >local.cfg <<EOF
main_config_file=$base/core.cfg
physical_html_path=$base/usr/share/nagios4/htdocs
url_html_path=/nagios4
use_authentication=0
use_pending_states=1
refresh_rate=5
EOF
mkdir -p run tmp archives results
exec 9>run/monitor.lock
flock -n 9 || { echo 'Nagios AMAN sudah aktif'; exit 1; }
cat >core.cfg <<EOF
log_file=$base/run/nagios.log
cfg_file=$base/services.cfg
object_cache_file=$base/run/objects.cache
status_file=$base/run/status.dat
status_update_interval=2
nagios_user=$(id -un)
nagios_group=$(id -gn)
lock_file=$base/run/core.pid
temp_file=$base/run/core.tmp
temp_path=$base/tmp
log_archive_path=$base/archives
check_result_path=$base/results
command_file=$base/run/command
state_retention_file=$base/run/retention.dat
debug_file=$base/run/debug.log
query_socket=$base/run/query.sock
check_external_commands=0
enable_notifications=0
illegal_macro_output_chars=|<>;&
interval_length=10
EOF
cat >probe <<'EOF'
#!/bin/bash
curl=/mnt/c/Windows/System32/curl.exe
case $1 in
    host) /mnt/c/Windows/System32/ping.exe -n 1 -w 1000 127.0.0.1 >/dev/null ;;
    web) "$curl" -fsS --max-time 4 http://127.0.0.1:8078/ | grep AMAN_PROJECT >/dev/null ;;
    api) "$curl" -fsS --max-time 4 'http://127.0.0.1:8078/api/index.php?action=health' | grep '"status":"OK"' >/dev/null ;;
    db) /mnt/c/xampp/mysql/bin/mysqladmin.exe --no-defaults -h127.0.0.1 -P33317 --connect-timeout=3 ping >/dev/null 2>&1 ;;
esac
if [[ $? == 0 ]]; then echo "OK - $1"; exit 0; fi
echo "CRITICAL - $1"; exit 2
EOF
chmod 700 probe
cat >services.cfg <<EOF
define timeperiod {
 timeperiod_name always
 alias Always
EOF
for day in monday tuesday wednesday thursday friday saturday sunday; do echo " $day 00:00-24:00" >>services.cfg; done
cat >>services.cfg <<EOF
}
define command {
 command_name probe
 command_line $base/probe \$ARG1\$
}
define command {
 command_name ignore
 command_line /bin/true
}
define contact {
 contact_name demo
 host_notification_period always
 service_notification_period always
 host_notification_commands ignore
 service_notification_commands ignore
 host_notifications_enabled 0
 service_notifications_enabled 0
}
define host {
 host_name AMAN
 address 127.0.0.1
 check_command probe!host
 check_interval 1
 retry_interval 1
 max_check_attempts 1
 contacts demo
 notification_period always
 check_period always
 notifications_enabled 0
}
EOF
for pair in Apache:web MariaDB:db Telemetri-SQL:api; do
cat >>services.cfg <<EOF
define service {
 host_name AMAN
 service_description ${pair%:*}
 check_command probe!${pair#*:}
 check_interval 1
 retry_interval 1
 max_check_attempts 1
 contacts demo
 notification_period always
 check_period always
 notifications_enabled 0
}
EOF
done
usr/sbin/nagios4 -v core.cfg >run/validation || { cat run/validation; exit 1; }
usr/sbin/nagios4 core.cfg >run/output 2>&1 9>&- &
pid=$!
python3 "$scripts/status-local.py" 9>&- &
web=$!
trap 'kill "$pid" "$web" 2>/dev/null || true; wait "$pid" "$web" || true' EXIT
trap 'exit' TERM INT
while kill -0 "$pid" 2>/dev/null && kill -0 "$web" 2>/dev/null; do
    sleep 5
    if [[ -s run/status.dat ]]; then
        date
        awk -F= '/service_description=/{service=$2} /plugin_output=/{if(service && $1 !~ /long_/){print service, $2; service=""}}' run/status.dat
    fi
done
tail run/output
exit 1
