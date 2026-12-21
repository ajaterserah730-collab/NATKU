#!/usr/bin/env bash
set -Eeuo pipefail

# ==========================================
# NEXUS SSH WORKSTATION
# Ubuntu 24.04 | Railway SSH | Claude Code
# ==========================================

log() {
    echo "[NEXUS] $*"
}

fail() {
    log "ERROR: $*"
    exit 1
}

# 1. SSH account and password
# Railway containers run as root; SSH login username is therefore root.
# ROOT_PASSWORD can override the default password when supplied.
SSH_USERNAME="root"
ROOT_PASSWORD="${ROOT_PASSWORD:-lionella}"

# 2. Prepare directories
mkdir -p \
    /root/.ssh \
    /root/projects \
    /var/run/sshd \
    /root/.claude

chmod 700 /root/.ssh
chmod 700 /root/.claude

# 3. Set root password
echo "${SSH_USERNAME}:${ROOT_PASSWORD}" | chpasswd
log "SSH username configured: ${SSH_USERNAME}"
log "SSH password configured (value hidden)."

# 4. Configure SSH public key
if [[ -n "${SSH_PUBLIC_KEY:-}" ]]; then
    touch /root/.ssh/authorized_keys

    if ! grep -Fxq "$SSH_PUBLIC_KEY" /root/.ssh/authorized_keys; then
        echo "$SSH_PUBLIC_KEY" >> /root/.ssh/authorized_keys
    fi

    chmod 600 /root/.ssh/authorized_keys
    log "SSH public key configured."
fi

# 5. Configure password authentication
SSH_AUTH="yes"

if [[ "${SSH_PASSWORD_AUTH:-true}" == "false" ]]; then
    if [[ ! -s /root/.ssh/authorized_keys ]]; then
        fail "SSH_PUBLIC_KEY wajib diisi sebelum password authentication dimatikan!"
    fi

    SSH_AUTH="no"
fi

# 6. Configure SSH server
mkdir -p /etc/ssh/sshd_config.d

cat > /etc/ssh/sshd_config.d/nexus.conf <<EOF
Port 22
ListenAddress 0.0.0.0
PermitRootLogin yes
PasswordAuthentication ${SSH_AUTH}
PubkeyAuthentication yes
KbdInteractiveAuthentication no
ChallengeResponseAuthentication no
UsePAM yes
AllowTcpForwarding yes
X11Forwarding no
ClientAliveInterval 60
ClientAliveCountMax 3
EOF

# 7. Generate persistent SSH host keys
for TYPE in rsa ecdsa ed25519; do
    KEY="/root/.ssh/ssh_host_${TYPE}_key"

    if [[ ! -f "$KEY" ]]; then
        ssh-keygen -q -t "$TYPE" -N "" -f "$KEY"
    fi

    chmod 600 "$KEY"
    echo "HostKey $KEY" >> /etc/ssh/sshd_config.d/nexus.conf
done

# 8. Configure shell
touch /root/.bashrc
touch /root/.bash_history

if ! grep -q "NEXUS_WORKSTATION_CONFIG" /root/.bashrc; then
cat >> /root/.bashrc <<'EOF'

# NEXUS_WORKSTATION_CONFIG

export HOME=/root
export PATH="$HOME/.local/bin:$PATH"
export EDITOR=nano

alias ll='ls -alF'
alias c='clear'
alias projects='cd ~/projects'
alias update='apt-get update'
alias sysinfo='uname -a'

EOF
fi

# 9. Configure Claude environment
if [[ -n "${ANTHROPIC_API_KEY:-}" ]]; then
    log "Anthropic API key detected."
fi

if [[ -n "${ANTHROPIC_AUTH_TOKEN:-}" ]]; then
    log "Anthropic auth token detected."
fi

# 10. Validate SSH configuration
if ! /usr/sbin/sshd -t; then
    fail "SSH configuration validation failed!"
fi

# 11. Attempt TCP Proxy provisioning when a Railway project token is supplied.
# Railway does not automatically create TCP proxies from Dockerfile EXPOSE.
# RAILWAY_TOKEN is optional; without it, create TCP Proxy once in Railway
# Settings > Networking > TCP Proxy, targeting internal port 22.
if [[ -n "${RAILWAY_TOKEN:-}" ]] && command -v railway >/dev/null 2>&1; then
    log "Checking Railway TCP Proxy configuration..."
    RAILWAY_ARGS=(--json)

    [[ -n "${RAILWAY_PROJECT_ID:-}" ]] && RAILWAY_ARGS+=(--project "$RAILWAY_PROJECT_ID")
    [[ -n "${RAILWAY_ENVIRONMENT_ID:-}" ]] && RAILWAY_ARGS+=(--environment "$RAILWAY_ENVIRONMENT_ID")
    [[ -n "${RAILWAY_SERVICE_ID:-}" ]] && RAILWAY_ARGS+=(--service "$RAILWAY_SERVICE_ID")

    if railway tcp-proxy list "${RAILWAY_ARGS[@]}" 2>/dev/null | grep -Eq '(:22|\"applicationPort\"[[:space:]]*:[[:space:]]*22|\"port\"[[:space:]]*:[[:space:]]*22)'; then
        log "TCP Proxy entry for port 22 appears to exist."
    else
        if railway tcp-proxy create --port 22 "${RAILWAY_ARGS[@]}" >/tmp/nexus-tcp-proxy.log 2>&1; then
            log "TCP Proxy creation request submitted for internal port 22."
        else
            log "TCP Proxy could not be created automatically. See /tmp/nexus-tcp-proxy.log"
            cat /tmp/nexus-tcp-proxy.log || true
        fi
    fi
elif [[ -n "${RAILWAY_SERVICE_ID:-}" ]]; then
    log "Automatic TCP Proxy setup skipped: add RAILWAY_TOKEN to Variables to allow CLI provisioning."
fi

# 12. Show environment information
log "=========================================="
log "       NEXUS SSH WORKSTATION"
log "=========================================="

log "Ubuntu: $(. /etc/os-release && echo "$PRETTY_NAME")"
log "Node.js: $(node -v)"
log "npm: $(npm -v)"
log "Python: $(python3 --version)"
log "Git: $(git --version)"
log "Claude: $(claude --version 2>/dev/null || echo 'Installed')"
log "tmux: $(tmux -V)"
log "Workspace: /root/projects"
log "SSH username: root"
log "SSH internal port: 22"

if [[ -n "${RAILWAY_TCP_PROXY_DOMAIN:-}" && -n "${RAILWAY_TCP_PROXY_PORT:-}" ]]; then
    log "SSH public endpoint: ${RAILWAY_TCP_PROXY_DOMAIN}:${RAILWAY_TCP_PROXY_PORT}"
else
    log "SSH public endpoint: waiting for Railway TCP Proxy on internal port 22"
fi

# 13. Start SSH server
log "Starting SSH server..."

/usr/sbin/sshd -D -e &
SSHD_PID=$!

cleanup() {
    log "Stopping SSH server..."
    kill "$SSHD_PID" 2>/dev/null || true
}

trap cleanup EXIT TERM INT

log "NEXUS SSH WORKSTATION READY!"
wait "$SSHD_PID"
