---
title: NEXUS SSH WORKSTATION2
description: Template server SSH siap pakai berbasis Docker dengan akses root.
tags:
  - ssh
  - server
  - utility
---

# NEXUS SSH WORKSTATION — Railway

## SSH login

- Username: `root`
- Default password: `lionella`
- Internal SSH port: `22`
- Workspace: `/root/projects`

`ROOT_PASSWORD` is optional. If set in Railway Variables, it overrides the default password. The banner file `scripts/nexus-banner` is preserved exactly as supplied.

**Security note:** `lionella` is a public, predictable default. Anyone who obtains the public TCP endpoint could try it. Set a unique `ROOT_PASSWORD` in Railway Variables before exposing the service, and prefer SSH key authentication (`SSH_PUBLIC_KEY`). Do not reuse this password elsewhere.

## Railway TCP Proxy

`EXPOSE 22` and `Port 22` make SSH listen on the container's internal port. They do not create a public TCP endpoint by themselves. Railway's TCP Proxy is a service networking setting.

For one-time setup in Railway:
1. Open the deployed service → **Settings** → **Networking** → **TCP Proxy**.
2. Create a proxy for internal port **22**.
3. Railway assigns a public hostname and external port. Connect using that hostname and assigned port (not necessarily port 22).

### Optional automatic provisioning

The image includes Railway CLI and an optional startup attempt to create the TCP proxy. To authorize this, add a Railway **project token** as `RAILWAY_TOKEN` in the service Variables. Railway-provided `RAILWAY_PROJECT_ID`, `RAILWAY_ENVIRONMENT_ID`, and `RAILWAY_SERVICE_ID` are used when available.

This authorization is not supplied automatically by Railway. Without `RAILWAY_TOKEN`, the service still deploys and SSH runs normally, but the TCP Proxy must be created once in the Railway dashboard. The startup attempt is best-effort; check Railway Settings → Networking after deployment.

## Optional variables

| Variable | Default | Purpose |
|---|---|---|
| `ROOT_PASSWORD` | `lionella` | Overrides the default root password |
| `SSH_PUBLIC_KEY` | empty | Adds an SSH public key |
| `SSH_PASSWORD_AUTH` | `true` | Set `false` to disable password login; requires `SSH_PUBLIC_KEY` |
| `RAILWAY_TOKEN` | empty | Optional authorization for TCP Proxy provisioning |
| `ANTHROPIC_API_KEY` | empty | Claude Code API key |
| `ANTHROPIC_AUTH_TOKEN` | empty | Claude Code auth token |

## Deploy

Deploy this repository to Railway using the included Dockerfile and `railway.json`. After deployment, verify the TCP Proxy endpoint in Railway Settings → Networking.
