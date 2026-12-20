FROM golang:1.23-alpine AS build-refresh
WORKDIR /src
COPY refresh/ ./
RUN CGO_ENABLED=0 GOOS=linux GOARCH=amd64 go build -trimpath -ldflags="-s -w" -o /refresh .

FROM python:3.12-alpine AS seeds
WORKDIR /src
COPY scripts/build_seeds.py ./
RUN python3 build_seeds.py --countries JP,KR,US,CA,VN,TH,MX,AR,AE,EC,HU,UA,RU --max-per-country 3 --out /seeds || true
RUN for cc in jp kr us ca vn th mx ar ae ec hu ua ru; do [ -f /seeds/$cc.yaml ] || printf 'proxies: []\n' > /seeds/$cc.yaml; done

FROM caddy:2-alpine AS edge-img

FROM alpine:3.20
RUN apk add --no-cache ca-certificates curl
RUN curl -fsSL -o /tmp/core.gz https://github.com/MetaCubeX/mihomo/releases/download/v1.19.35/mihomo-linux-amd64-compatible-v1.19.35.gz && gzip -d /tmp/core.gz && mv /tmp/core /usr/local/bin/core
COPY rootfs/ /
COPY --from=seeds /seeds/ /etc/app/seeds/
COPY --from=edge-img /usr/bin/caddy /usr/local/bin/edge
COPY --from=build-refresh /refresh /usr/local/bin/refresh
RUN chmod +x /usr/local/bin/start.sh /usr/local/bin/core /usr/local/bin/edge /usr/local/bin/refresh
EXPOSE 3000
CMD ["/bin/sh", "/usr/local/bin/start.sh"]
