#!/bin/sh
# Generates (or reuses) Reality credentials, writes the sing-box config,
# prints the client share-link, then starts sing-box.
set -eu

SB=/usr/local/bin/sing-box

# --- Config via env (sane defaults, all overridable) ---
PORT="${PORT:-8443}"                       # internal port the Railway TCP proxy points at
SNI="${SNI:-www.microsoft.com}"            # camouflaged TLS site (must support TLS1.3 + H2)
FLOW="${FLOW:-xtls-rprx-vision}"           # XTLS Vision flow
LOG_LEVEL="${LOG_LEVEL:-warn}"
NAME="${NAME:-railway-reality}"

# --- UUID ---
if [ -z "${UUID:-}" ]; then
    UUID="$($SB generate uuid)"
fi

# --- Reality X25519 keypair ---
# sing-box can't derive a public key from a private one, so supply BOTH or NEITHER.
if [ -z "${PRIVATE_KEY:-}" ]; then
    KP="$($SB generate reality-keypair)"
    PRIVATE_KEY="$(printf '%s\n' "$KP" | sed -n '1p' | awk '{print $NF}')"
    PUBLIC_KEY="$(printf '%s\n'  "$KP" | sed -n '2p' | awk '{print $NF}')"
else
    if [ -z "${PUBLIC_KEY:-}" ]; then
        echo "ERROR: PRIVATE_KEY is set but PUBLIC_KEY is missing. sing-box can't derive it; set both or neither." >&2
        exit 1
    fi
fi

# --- short_id (8 hex chars if not supplied) ---
if [ -z "${SHORT_ID:-}" ]; then
    SHORT_ID="$(od -An -tx1 -N4 /dev/urandom | tr -d ' \n')"
fi

export UUID PRIVATE_KEY PUBLIC_KEY SHORT_ID

# --- Write sing-box config ---
mkdir -p /etc/sing-box
cat > /etc/sing-box/config.json <<EOF
{
  "log": { "level": "${LOG_LEVEL}", "timestamp": true },
  "inbounds": [
    {
      "type": "vless",
      "tag": "vless-reality-in",
      "listen": "::",
      "listen_port": ${PORT},
      "users": [
        { "name": "u", "uuid": "${UUID}", "flow": "${FLOW}" }
      ],
      "tls": {
        "enabled": true,
        "server_name": "${SNI}",
        "reality": {
          "enabled": true,
          "handshake": { "server": "${SNI}", "server_port": 443 },
          "private_key": "${PRIVATE_KEY}",
          "short_id": ["${SHORT_ID}"]
        }
      }
    }
  ],
  "outbounds": [
    { "type": "direct", "tag": "direct" }
  ]
}
EOF

echo ">> Validating config..."
"$SB" check -c /etc/sing-box/config.json

echo "================ VLESS-REALITY (sing-box) ================"
echo " Listening : [::]:${PORT}   (Railway TCP proxy 内部端口需与此一致)"
echo " UUID      : ${UUID}"
echo " Public key: ${PUBLIC_KEY}"
echo " Short ID  : ${SHORT_ID}"
echo " SNI       : ${SNI}"
echo " Flow      : ${FLOW}"
if [ -n "${SERVER_ADDR:-}" ]; then
    echo " Share link: vless://${UUID}@${SERVER_ADDR}?encryption=none&flow=${FLOW}&security=reality&sni=${SNI}&fp=chrome&pbk=${PUBLIC_KEY}&sid=${SHORT_ID}&type=tcp&headerType=none#${NAME}"
else
    echo " Share link: (先去 Railway 开启 TCP Proxy 拿到 host:port,"
    echo "              再设置环境变量 SERVER_ADDR=<host:port> 重新部署即可打印可用链接)"
fi
echo "==========================================================="

exec "$SB" run -c /etc/sing-box/config.json
