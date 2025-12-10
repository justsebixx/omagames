#!/bin/bash

# Script de mise à jour de l'API Godot sur VPS
# Usage: ./deploy-update.sh

set -e

echo "🔄 Mise à jour de l'API Godot..."

# Aller dans le répertoire du projet
cd /opt/godot-api/sae-but-3-omagames

# Sauvegarder l'ancien JAR
echo "📦 Sauvegarde de l'ancien JAR..."
if [ -f "/opt/godot-api/api-springboot-1.0.0.jar" ]; then
    sudo cp /opt/godot-api/api-springboot-1.0.0.jar /opt/godot-api/api-springboot-1.0.0.jar.backup
fi

# Tirer les dernières modifications
echo "⬇️  Récupération des modifications..."
sudo git fetch origin
sudo git checkout feat/test-API
sudo git pull origin feat/test-API

# Compiler l'application
echo "🔨 Compilation de l'application..."
cd API
sudo mvn clean package -DskipTests

# Copier le nouveau JAR
echo "📋 Copie du nouveau JAR..."
sudo cp target/api-springboot-1.0.0.jar /opt/godot-api/api-springboot-1.0.0.jar

# Redémarrer le service
echo "🔄 Redémarrage du service..."
sudo systemctl restart godot-api

# Attendre un peu
sleep 3

# Vérifier le statut
echo "✅ Vérification du statut..."
sudo systemctl status godot-api --no-pager

echo ""
echo "🎉 Mise à jour terminée !"
echo "📊 Pour voir les logs en temps réel : sudo journalctl -u godot-api -f"
