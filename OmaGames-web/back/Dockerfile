FROM node:20.19-alpine

WORKDIR /app

# Copier package.json
COPY package*.json ./

# Installer les dépendances en tant que root
RUN npm install --ignore-scripts

# Copier le reste des fichiers
COPY . .

# Changer le propriétaire de tous les fichiers vers l'utilisateur node
RUN chown -R node:node /app

# Basculer vers l'utilisateur non-root
USER node

EXPOSE 5000

CMD ["npm", "start"]
