FROM node:20.19 AS builder

WORKDIR /app

COPY package*.json ./
RUN npm install --ignore-scripts

COPY . .

ENV VITE_API_URL=http://localhost:5000/api

RUN npm run build

FROM nginx:stable-alpine AS production

RUN addgroup -g 1001 -S nodejs && adduser -S nodejs -u 1001

COPY nginx.conf /etc/nginx/conf.d/default.conf

COPY --from=builder /app/dist /usr/share/nginx/html

RUN chown -R nodejs:nodejs /usr/share/nginx/html && \
    chown -R nodejs:nodejs /var/cache/nginx && \
    chown -R nodejs:nodejs /var/log/nginx && \
    chown -R nodejs:nodejs /etc/nginx/conf.d

RUN touch /var/run/nginx.pid && \
    chown -R nodejs:nodejs /var/run/nginx.pid

# Basculer vers l'utilisateur non-root
USER nodejs

EXPOSE 80

CMD ["nginx", "-g", "daemon off;"]