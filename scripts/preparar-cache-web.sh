#!/usr/bin/env bash
set -euo pipefail

sudo docker run --rm -i --network host \
  --volumes-from 'GNS3.WEB-CAJA.0c301de9-a6fb-4905-ab86-9947ba778a42' \
  --entrypoint /bin/sh lab-web:1.0 -e <<'REPARAR'
m1_dir=/gns3volumes/etc/network
test -s "$m1_dir/m1-start-web.sh"
test -s "$m1_dir/sshd_m1.conf"
m1_cache=$(mktemp -d "$m1_dir/m1-apk-nueva.XXXXXX")

apk update
apk fetch --recursive --output "$m1_cache" \
    openssl libssl3 openssh-server openssh-keygen
apk --no-network --no-cache --repositories-file /dev/null \
    add "$m1_cache"/*.apk

mkdir -p /run/sshd
ssh-keygen -A
/usr/sbin/sshd -t -f "$m1_dir/sshd_m1.conf"
nginx -t

if [ -d "$m1_dir/m1-apk" ]; then
    mv "$m1_dir/m1-apk" "$m1_dir/m1-apk-anterior-$(date +%s)"
fi
mv "$m1_cache" "$m1_dir/m1-apk"
echo 'CACHE CORREGIDA: INSTALACION Y CONFIGURACIONES VERIFICADAS'
REPARAR
