# syntax=docker/dockerfile:1
# IDE de teste Eiwa: toolchain oficial + openvscode-server.
# Build/push: docker buildx build --platform linux/amd64 -t leodouglas/eiwa-ide:v0.0.110-2 --push .
FROM eiwac/eiwa:v0.0.110

ARG OPENVSCODE_VERSION=1.109.5
ARG EIWA_EXT_VERSION=0.2.1
ARG TARGETARCH

USER root
RUN set -eux; \
    case "$TARGETARCH" in \
      amd64|x86_64) ide_arch=x64 ;; \
      arm64|aarch64) ide_arch=arm64 ;; \
      *) echo "unsupported arch: $TARGETARCH" >&2; exit 1 ;; \
    esac; \
    apt-get update; \
    apt-get install -y --no-install-recommends ca-certificates curl; \
    curl -fsSL "https://github.com/gitpod-io/openvscode-server/releases/download/openvscode-server-v${OPENVSCODE_VERSION}/openvscode-server-v${OPENVSCODE_VERSION}-linux-${ide_arch}.tar.gz" \
      | tar -xz -C /opt; \
    mv "/opt/openvscode-server-v${OPENVSCODE_VERSION}-linux-${ide_arch}" /opt/openvscode-server; \
    rm -rf /var/lib/apt/lists/*; \
    id -u dev >/dev/null 2>&1 || useradd --create-home --uid 1000 --shell /bin/bash dev; \
    mkdir -p /workspace /home/dev /opt/eiwa-extensions; \
    chown -R dev:dev /workspace /home/dev /opt/eiwa-extensions

USER dev
RUN curl -fsSL --compressed \
      "https://marketplace.visualstudio.com/_apis/public/gallery/publishers/eiwa-lang/vsextensions/eiwa-lang/${EIWA_EXT_VERSION}/vspackage" \
      -o /tmp/eiwa-lang.vsix \
    && /opt/openvscode-server/bin/openvscode-server --install-extension /tmp/eiwa-lang.vsix \
         --extensions-dir /opt/eiwa-extensions \
    && rm -f /tmp/eiwa-lang.vsix \
    && /opt/openvscode-server/bin/openvscode-server --list-extensions \
         --extensions-dir /opt/eiwa-extensions | grep -q '^eiwa-lang\.eiwa-lang$'

ENV HOME=/home/dev
WORKDIR /workspace
EXPOSE 3000
ENTRYPOINT ["/opt/openvscode-server/bin/openvscode-server"]
CMD ["--host", "0.0.0.0", \
     "--port", "3000", \
     "--without-connection-token", \
     "--disable-telemetry", \
     "--extensions-dir", "/opt/eiwa-extensions", \
     "--default-folder", "/workspace"]
