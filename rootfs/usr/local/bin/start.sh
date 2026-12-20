#!/bin/sh
mkdir -p /tmp/lists /etc/app/feed /tmp/app
for f in /etc/app/seeds/*.yaml; do
  b=$(basename "$f")
  [ -f "/tmp/lists/$b" ] || cp "$f" "/tmp/lists/$b"
done
sed "s/<YOUR_UUID>/${APP_UUID}/g" /etc/app/core.yaml > /tmp/app/core.yaml
sed "s/<YOUR_FEED_TOKEN>/${FEED_TOKEN}/g" /etc/app/edge.conf > /tmp/app/edge.conf
: > /tmp/app/links.txt
for cc in $(cat /etc/app/seeds/countries.txt); do
  lc=$(echo "$cc" | tr 'A-Z' 'a-z')
  echo "vless://${APP_UUID}@${APP_DOMAIN}:443?encryption=none&security=tls&sni=${APP_DOMAIN}&fp=chrome&type=ws&host=${APP_DOMAIN}&path=%2Fch%2F${lc}#${cc}-Home" >> /tmp/app/links.txt
done
base64 -w0 /tmp/app/links.txt > /etc/app/feed/list.txt
GOMEMLIMIT=280MiB /usr/local/bin/core -d /tmp -f /tmp/app/core.yaml &
GOMEMLIMIT=48MiB /usr/local/bin/refresh &
exec env GOMEMLIMIT=64MiB /usr/local/bin/edge run --config /tmp/app/edge.conf --adapter caddyfile
