
FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive \
    TZ=Asia/Jakarta \
    LANG=C.UTF-8 \
    LC_ALL=C.UTF-8

RUN apt-get update && apt-get install -y --no-install-recommends \
    openssh-server sudo ca-certificates curl wget git gnupg \
    nano vim-tiny less tmux screen htop btop \
    jq ripgrep fd-find unzip zip xz-utils \
    build-essential python3 python3-pip python3-venv \
    python3-dev pipx iproute2 iputils-ping dnsutils \
    net-tools procps lsof file rsync tini zsh \
    bash-completion \
    && rm -rf /var/lib/apt/lists/*

# Node.js 22 LTS
RUN install -d -m 0755 /etc/apt/keyrings \
    && curl -fsSL https://deb.nodesource.com/gpgkey/nodesource-repo.gpg.key \
       | gpg --dearmor -o /etc/apt/keyrings/nodesource.gpg \
    && chmod a+r /etc/apt/keyrings/nodesource.gpg \
    && echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/nodesource.gpg] https://deb.nodesource.com/node_22.x nodistro main" \
       > /etc/apt/sources.list.d/nodesource.list \
    && apt-get update \
    && apt-get install -y nodejs \
    && npm install -g pnpm yarn @anthropic-ai/claude-code @railway/cli \
    && rm -rf /var/lib/apt/lists/*

RUN mkdir -p /var/run/sshd /opt/nexus \
    && ssh-keygen -A

COPY scripts/entrypoint.sh /usr/local/bin/nexus-entrypoint
COPY scripts/nexus-banner /etc/profile.d/nexus-banner.sh
COPY scripts/claude-launcher.sh /usr/local/bin/cl
COPY scripts/railway-tcp-proxy.sh /usr/local/bin/nexus-railway-tcp-proxy

RUN chmod +x /usr/local/bin/nexus-entrypoint \
    /usr/local/bin/cl \
    /usr/local/bin/nexus-railway-tcp-proxy \
    && chmod 644 /etc/profile.d/nexus-banner.sh

EXPOSE 22

ENTRYPOINT ["/usr/bin/tini", "--", "/usr/local/bin/nexus-entrypoint"]
