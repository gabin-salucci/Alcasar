#!/bin/bash

set -e

if [ "$EUID" -ne 0 ]; then
  echo "Lancer en root"
  exit 1
fi

CSV_FILE=$1

while IFS=';' read -r login password groupe nom prenom email; do
    alcasar-user.sh --add --login "$login" --password "$password" --group "$groupe"
done < <(tail -n +2 "$CSV_FILE")

echo "Import terminé."
