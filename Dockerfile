# sing-box VLESS-REALITY server for Railway
# Base = debian-slim (glibc): the official sing-box binary is glibc-linked
# (it ships libcronet.so), so it cannot run on alpine/musl.
# Multi-arch (amd64/arm64). Version auto-pinned to the latest sing-box release.
FROM debian:stable-slim

# Optionally pin a version, e.g. docker build --build-arg SINGBOX_VERSION=v1.13.14 .
ARG SINGBOX_VERSION=

RUN set -eux; \
    apt-get update; \
    apt-get install -y --no-install-recommends ca-certificates wget tzdata; \
    rm -rf /var/lib/apt/lists/*; \
    ARCH="$(uname -m)"; \
    case "$ARCH" in \
        x86_64)  ARCH="amd64" ;; \
        aarch64) ARCH="arm64" ;; \
        *) echo "unsupported arch: $ARCH" >&2; exit 1 ;; \
    esac; \
    if [ -z "$SINGBOX_VERSION" ]; then \
        SINGBOX_VERSION="$(wget -qO- https://api.github.com/repos/SagerNet/sing-box/releases/latest \
            | sed -n 's/.*"tag_name": *"\([^"]*\)".*/\1/p' | head -1)"; \
    fi; \
    [ -n "$SINGBOX_VERSION" ] || { echo "failed to resolve sing-box version" >&2; exit 1; }; \
    VER="${SINGBOX_VERSION#v}"; \
    echo "Installing sing-box ${SINGBOX_VERSION} (linux-${ARCH})"; \
    wget -qO /tmp/sb.tar.gz \
        "https://github.com/SagerNet/sing-box/releases/download/${SINGBOX_VERSION}/sing-box-${VER}-linux-${ARCH}.tar.gz"; \
    mkdir -p /tmp/sb; \
    tar -xzf /tmp/sb.tar.gz -C /tmp/sb; \
    BIN="$(find /tmp/sb -type f -name sing-box | head -1)"; \
    [ -n "$BIN" ] || { echo "sing-box binary not found in archive" >&2; exit 1; }; \
    install -m 0755 "$BIN" /usr/local/bin/sing-box; \
    CRONET="$(find /tmp/sb -type f -name 'libcronet.so' | head -1)"; \
    [ -z "$CRONET" ] || install -m 0755 "$CRONET" /usr/local/bin/libcronet.so; \
    rm -rf /tmp/sb /tmp/sb.tar.gz; \
    echo ">> installed:"; /usr/local/bin/sing-box version

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

EXPOSE 8443

ENTRYPOINT ["/entrypoint.sh"]
