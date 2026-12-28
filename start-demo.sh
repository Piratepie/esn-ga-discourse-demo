#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# ESN General Assembly Discourse Demo — One-Command Launcher (macOS / Linux / WSL)
# Restores the full ESN-branded GA Discourse demo (~8.6 MB snapshot) on localhost:3000
# ==============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC_DIR="${DISCOURSE_SRC_DIR:-$SCRIPT_DIR/discourse-src}"
CONTAINER_NAME="${DISCOURSE_CONTAINER:-discourse_dev}"
BACKUP_DUMP="$SCRIPT_DIR/backup/discourse_development.dump"
BACKUP_UPLOADS="$SCRIPT_DIR/backup/uploads.tar.gz"

echo "==> ESN General Assembly Discourse Demo Launcher"

# 1. Clone Discourse shallowly if not already present
if [ ! -f "$SRC_DIR/Gemfile" ]; then
  echo "==> Cloning Discourse source into $SRC_DIR (shallow clone)..."
  git clone --depth 1 https://github.com/discourse/discourse.git "$SRC_DIR"
fi

# 2. Boot discourse_dev container using Discourse's official Docker dev helper
if ! docker ps --format '{{.Names}}' | grep -qx "$CONTAINER_NAME"; then
  echo "==> Starting $CONTAINER_NAME via Discourse boot_dev..."
  (cd "$SRC_DIR" && bin/docker/boot_dev --init)
else
  echo "==> Container $CONTAINER_NAME is already running."
fi

# 3. Copy snapshot into container and restore Postgres + uploads
echo "==> Copying ESN demo snapshot into $CONTAINER_NAME..."
docker cp "$BACKUP_DUMP" "$CONTAINER_NAME:/tmp/discourse_development.dump"
docker cp "$BACKUP_UPLOADS" "$CONTAINER_NAME:/tmp/uploads.tar.gz"

echo "==> Restoring PostgreSQL database (discourse_development)..."
docker exec -u postgres "$CONTAINER_NAME" bash -lc '
  psql -c "SELECT pg_terminate_backend(pid) FROM pg_stat_activity WHERE datname = '\''discourse_development'\'' AND pid <> pg_backend_pid();" >/dev/null 2>&1 || true
  dropdb --if-exists discourse_development
  createdb -O discourse discourse_development
  pg_restore --no-owner --no-privileges -d discourse_development /tmp/discourse_development.dump || true
'

echo "==> Restoring uploaded ESN logos, 11 avatars, and embedded visuals..."
docker exec "$CONTAINER_NAME" bash -lc '
  rm -rf /src/public/uploads
  tar -xzf /tmp/uploads.tar.gz -C /src/public
  chown -R discourse:discourse /src/public/uploads
'

echo "==> Running any pending migrations and clearing Redis cache..."
docker exec -u discourse "$CONTAINER_NAME" bash -lc '
  cd /src
  bundle exec rails db:migrate
  redis-cli FLUSHALL >/dev/null 2>&1 || true
'

echo ""
echo "==> Starting Discourse dev server at http://localhost:3000 ..."
echo "    MailHog (test emails): http://localhost:8025"
echo "    Admin login:           admin@localhost.test / LocalAdmin123456!"
echo "    Demo NB login:         nb_demo_belgium / EsnDemoPassword2026!"
echo "    Press Ctrl+C to stop the web server."
echo ""
(cd "$SRC_DIR" && bin/docker/rails s)
