# 🚀 Guide de Mise à Jour de l'API sur VPS

## ✅ Étapes rapides (RECOMMANDÉ)

### 1. Connexion SSH au VPS

```bash
ssh root@87.106.90.220
# ou
ssh votre_utilisateur@87.106.90.220
```

### 2. Aller dans le répertoire du projet

```bash
cd /opt/godot-api/sae-but-3-omagames
```

### 3. Récupérer les modifications

```bash
git fetch origin
git checkout feat/test-API
git pull origin feat/test-API
```

### 4. Compiler l'application

```bash
cd API
mvn clean package -DskipTests
```

### 5. Copier le nouveau JAR

```bash
sudo cp target/api-springboot-1.0.0.jar /opt/godot-api/api-springboot-1.0.0.jar
```

### 6. Redémarrer le service

```bash
sudo systemctl restart godot-api
```

### 7. Vérifier le statut

```bash
sudo systemctl status godot-api
```

### 8. Voir les logs

```bash
sudo journalctl -u godot-api -f
```

---

## 🔧 Option Alternative : Script Automatique

Si vous préférez utiliser le script automatique :

### 1. Copier le script sur le VPS

Depuis votre machine Windows (PowerShell) :

```powershell
scp c:\Users\theod\Documents\omagames\sae-but-3-omagames\deploy-update.sh root@87.106.90.220:/tmp/
```

### 2. Sur le VPS, exécuter le script

```bash
ssh root@87.106.90.220
chmod +x /tmp/deploy-update.sh
/tmp/deploy-update.sh
```

---

## 📝 Modifications déployées

Cette mise à jour corrige le problème de déconnexion WebSocket (code 101 et 1011) :

✅ **Ajout d'un handler pour les pings** - maintient les connexions actives
✅ **Configuration taille max des messages** - accepte jusqu'à 1 MB
✅ **Amélioration de la gestion d'erreurs** - plus robuste
✅ **Synchronisation thread-safe** - évite les conflits d'envoi

---

## 🧪 Tester après le déploiement

### Vérifier que l'API fonctionne

```bash
curl http://87.106.90.220:8080/actuator/health
```

### Tester le WebSocket

Depuis Godot, lancez une partie multijoueur. Le 2ème client ne devrait plus être déconnecté !

---

## 🐛 En cas de problème

### Voir les logs détaillés

```bash
sudo journalctl -u godot-api -n 200 --no-pager
```

### Restaurer l'ancien JAR

```bash
sudo cp /opt/godot-api/api-springboot-1.0.0.jar.backup /opt/godot-api/api-springboot-1.0.0.jar
sudo systemctl restart godot-api
```

### Vérifier les ports

```bash
sudo netstat -tulpn | grep 8080
```

---

## 📊 Commandes utiles

```bash
# Voir les logs en temps réel
sudo journalctl -u godot-api -f

# Redémarrer le service
sudo systemctl restart godot-api

# Arrêter le service
sudo systemctl stop godot-api

# Démarrer le service
sudo systemctl start godot-api

# Vérifier le statut
sudo systemctl status godot-api
```
