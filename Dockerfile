# sing-box VLESS-REALITY server for Railway
# Multi-arch (amd64/arm64). Version auto-pinned to the latest sing-box release.
FROM alpine:3.20

# Optionally pin a version, e.g. docker build --build-arg SINGBOX_VERSION=v1.12.4 .
ARG SINGBOX_VERSION=

RUN set -eux; \
    apk add --no-cache ca-certificates wget tzdata; \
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
    VER="${SINGBOX_VERSION#v}"; \
    echo "Installing sing-box ${SINGBOX_VERSION} (linux-${ARCH})"; \
    wget -qO /tmp/sb.tar.gz \
        "https://github.com/SagerNet/sing-box/releases/download/${SINGBOX_VERSION}/sing-box-${VER}-linux-${ARCH}.tar.gz"; \
    tar -xzf /tmp/sb.tar.gz -C /usr/local/bin --strip-components=1 \
        "sing-box-${VER}-linux-${ARCH}/sing-box"; \
    chmod +x /usr/local/bin/sing-box; \
    rm -f /tmp/sb.tar.gz

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

EXPOSE 8443

ENTRYPOINT ["/entrypoint.sh"]
