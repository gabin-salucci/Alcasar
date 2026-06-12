#!/bin/bash

set -e

if [ "$EUID" -ne 0 ]; then
  echo "Lancer en root"
  exit 1
fi

alcasar-user.sh --add --login "admin.ecole" --password "Admin@2024!" --group "admin"
alcasar-user.sh --add --login "testuser" --password "Test@2024!" --group "eleves"

radtest testuser "Test@2024!" 127.0.0.1 0 testing123

alcasar-bl.sh --update

echo "Utilisateurs créés et listes noires mises à jour."
echo "Interface admin : https://192.168.182.1/acc/"
