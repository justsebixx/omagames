# ---- BUILD STAGE ----
FROM node:20.19 AS builder

WORKDIR /app

COPY package*.json ./
RUN npm install

COPY . .

# Variables d'environnement pour le build Vite
ENV VITE_API_URL=http://localhost:5000/api

RUN npm run build

# ---- RUN STAGE ----
FROM nginx:stable-alpine AS production

# Copier la configuration Nginx personnalisée
COPY nginx.conf /etc/nginx/conf.d/default.conf

COPY --from=builder /app/dist /usr/share/nginx/html

EXPOSE 80

CMD ["nginx", "-g", "daemon off;"]
