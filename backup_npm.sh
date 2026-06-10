#!/bin/bash
# Nginx Proxy Manager Backup Script
# Run this script with sudo: sudo ./backup_npm.sh

BACKUP_PATH="/home/sreeram/docker/nginx-proxy-backup.tar.gz"
SOURCE_PATH="/home/sreeram/docker/nginx-proxy"

echo "Creating compressed backup of Nginx Proxy Manager..."
if [ "$EUID" -ne 0 ]; then
  echo "Error: Please run this script with sudo."
  exit 1
fi

if [ -f "$BACKUP_PATH" ]; then
  echo "Existing backup found. Overwriting..."
  rm -f "$BACKUP_PATH"
fi

tar -czf "$BACKUP_PATH" -C "/home/sreeram/docker" "nginx-proxy"

if [ $? -eq 0 ]; then
  echo "Backup successfully created at: $BACKUP_PATH"
  chmod 644 "$BACKUP_PATH"
  chown sreeram:sreeram "$BACKUP_PATH"
else
  echo "Error: Backup failed."
  exit 1
fi
