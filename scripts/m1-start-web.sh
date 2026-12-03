#!/bin/sh
set -e

if ! command -v sshd >/dev/null 2>&1; then
    apk add --no-network /etc/network/m1-apk/*.apk
fi

id labuser >/dev/null 2>&1 || adduser -D -s /bin/sh labuser
chpasswd -e < /etc/network/m1-private/labuser.hash

mkdir -p /run/sshd /etc/ssh
cp /etc/network/m1-private/ssh_host_* /etc/ssh/
chown root:root /etc/ssh/ssh_host_*
chmod 600 /etc/ssh/ssh_host_*_key
chmod 644 /etc/ssh/ssh_host_*_key.pub

/usr/sbin/sshd -t -f /etc/network/sshd_m1.conf
/usr/sbin/sshd -f /etc/network/sshd_m1.conf

exec nginx -g "daemon off;"
