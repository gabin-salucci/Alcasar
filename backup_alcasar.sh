#!/bin/bash

set -e

if [ "$EUID" -ne 0 ]; then
  echo "Lancer en root"
  exit 1
fi

DATE=$(date +%Y%m%d_%H%M%S)
BACKUP_DIR="/root/backups"
mkdir -p $BACKUP_DIR

tar czf $BACKUP_DIR/alcasar_config_$DATE.tar.gz \
    /etc/raddb/ \
    /etc/chilli/ \
    /var/www/html/alcasar-web/

echo "Sauvegarde créée : $BACKUP_DIR/alcasar_config_$DATE.tar.gz"
