#!/bin/bash
# ==============================================================================
# Enterprise Home Server Backup Script
# ==============================================================================
# Backs up compose files, environment configurations, and stateful databases.
# Automatically rotates backups older than 7 days.

set -e

BACKUP_ROOT="/home/sreeram/docker/infra/backups"
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
BACKUP_DIR="${BACKUP_ROOT}/backup_${TIMESTAMP}"
LOG_FILE="${BACKUP_ROOT}/backup.log"

# Redirect stdout and stderr to log file
exec > >(tee -ia "${LOG_FILE}") 2>&1

echo "========================================================================"
echo "Backup started at $(date)"
echo "========================================================================"

# Ensure directories exist
mkdir -p "$BACKUP_DIR"

# ------------------------------------------------------------------------------
# 1. PostgreSQL Databases (Immich, Docmost)
# ------------------------------------------------------------------------------
echo "Dumping PostgreSQL databases..."

# Immich Database
if docker ps --format '{{.Names}}' | grep -q "^immich_postgres$"; then
    echo "Snapshotting Immich PostgreSQL..."
    # We retrieve DB credentials from env if possible, or fall back to default postgres user
    docker exec -t immich_postgres pg_dumpall -U postgres | gzip > "${BACKUP_DIR}/immich_postgres_dump.sql.gz"
else
    echo "WARNING: immich_postgres container is not running. Skipping."
fi

# ------------------------------------------------------------------------------
# 2. SQLite / Flat File Databases (Vaultwarden, Uptime Kuma)
# ------------------------------------------------------------------------------
echo "Backing up SQLite databases..."

# Vaultwarden (Gracefully stop container to avoid locking, copy data, restart)
if docker ps --format '{{.Names}}' | grep -q "^vaultwarden$"; then
    echo "Stopping vaultwarden container for transaction-safe copy..."
    docker stop vaultwarden
    mkdir -p "${BACKUP_DIR}/vaultwarden"
    cp -rp /home/sreeram/docker/infra/services/vault/vw-data "${BACKUP_DIR}/vaultwarden/"
    echo "Starting vaultwarden container..."
    docker start vaultwarden
else
    echo "WARNING: vaultwarden container is not running. Performing hot-copy of vw-data."
    mkdir -p "${BACKUP_DIR}/vaultwarden"
    cp -rp /home/sreeram/docker/infra/services/vault/vw-data "${BACKUP_DIR}/vaultwarden/"
fi

# Uptime Kuma
if docker ps --format '{{.Names}}' | grep -q "^uptimekuma$"; then
    echo "Stopping uptimekuma container for transaction-safe copy..."
    docker stop uptimekuma
    mkdir -p "${BACKUP_DIR}/uptimekuma"
    # Uptime kuma uses a volume, we copy its persistent files from host path or volume mount
    # If the user uses a relative path we copy that, else we snapshot volume files
    if [ -d "/home/sreeram/docker/infra/services/uptimekuma/data" ]; then
        cp -rp /home/sreeram/docker/infra/services/uptimekuma/data "${BACKUP_DIR}/uptimekuma/"
    fi
    echo "Starting uptimekuma..."
    docker start uptimekuma
else
    if [ -d "/home/sreeram/docker/infra/services/uptimekuma/data" ]; then
        mkdir -p "${BACKUP_DIR}/uptimekuma"
        cp -rp /home/sreeram/docker/infra/services/uptimekuma/data "${BACKUP_DIR}/uptimekuma/"
    fi
fi

# ------------------------------------------------------------------------------
# 3. Infrastructure & Compose Configurations
# ------------------------------------------------------------------------------
echo "Compressing Docker Compose files, dynamic configs, and secrets..."
# We backup the whole /home/sreeram/docker/infra folder, excluding the backups folder
tar -czf "${BACKUP_DIR}/infra_configurations.tar.gz" \
    --exclude="/home/sreeram/docker/infra/backups" \
    -C /home/sreeram/docker/infra .

# ------------------------------------------------------------------------------
# 4. Final Packaging
# ------------------------------------------------------------------------------
echo "Packaging complete backup archive..."
tar -czf "${BACKUP_ROOT}/hserver_backup_${TIMESTAMP}.tar.gz" -C "${BACKUP_ROOT}" "backup_${TIMESTAMP}"
rm -rf "${BACKUP_DIR}"

# ------------------------------------------------------------------------------
# 5. Rotate Backups (Keep only last 7 days)
# ------------------------------------------------------------------------------
echo "Cleaning up backups older than 7 days..."
find "${BACKUP_ROOT}" -name "hserver_backup_*.tar.gz" -type f -mtime +7 -exec rm -f {} \;

echo "========================================================================"
echo "Backup completed successfully at $(date)"
echo "========================================================================"
