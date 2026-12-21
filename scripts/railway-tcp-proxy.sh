#!/usr/bin/env bash
set -Eeuo pipefail

# Optional helper for manually creating the Railway TCP proxy.
# Run from a Railway-linked project with RAILWAY_TOKEN configured.
if [[ -z "${RAILWAY_TOKEN:-}" ]]; then
  echo "Set RAILWAY_TOKEN first; TCP Proxy cannot be provisioned without Railway authorization."
  exit 1
fi

args=(--json)
[[ -n "${RAILWAY_PROJECT_ID:-}" ]] && args+=(--project "$RAILWAY_PROJECT_ID")
[[ -n "${RAILWAY_ENVIRONMENT_ID:-}" ]] && args+=(--environment "$RAILWAY_ENVIRONMENT_ID")
[[ -n "${RAILWAY_SERVICE_ID:-}" ]] && args+=(--service "$RAILWAY_SERVICE_ID")

railway tcp-proxy create --port 22 "${args[@]}"
