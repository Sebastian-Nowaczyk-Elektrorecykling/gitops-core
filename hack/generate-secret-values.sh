#!/usr/bin/env sh
set -eu

random_value() {
  if command -v openssl >/dev/null 2>&1; then
    openssl rand -base64 36 | tr -d '\n'
  else
    LC_ALL=C tr -dc 'A-Za-z0-9' </dev/urandom | head -c 48
  fi
}

cat <<VALUES
CHANGE_ME_KEYCLOAK_ADMIN_PASSWORD=$(random_value)
CHANGE_ME_ARGOCD_OIDC_CLIENT_SECRET=$(random_value)
CHANGE_ME_GITEA_OIDC_CLIENT_SECRET=$(random_value)
CHANGE_ME_GITEA_ADMIN_PASSWORD=$(random_value)
VALUES
