FROM node:18-alpine AS builder

WORKDIR /app

# Copiar package.json i package-lock.json
COPY package*.json ./

# Instal·lar dependències
#RUN npm ci --only=production
RUN npm install 

# Etapa de producció
FROM node:18-alpine

WORKDIR /app

# Crear usuari no-root per a seguretat
RUN addgroup -g 1001 -S nodejs && \
    adduser -S nodejs -u 1001

# Copiar dependències de l'etapa builder
COPY --from=builder /app/node_modules ./node_modules

# Copiar codi font
COPY src ./src

# Copiar fitxers de configuració
COPY package*.json ./

# Canviar propietari dels fitxers
RUN chown -R nodejs:nodejs /app

# Canviar a usuari no-root
USER nodejs

# Variables d'entorn
ENV NODE_ENV=production
ENV PORT=3000

# Exposar port
EXPOSE 3000

# Comanda d'inici
CMD ["node", "src/index.js"]

# Labels per a metadades
LABEL maintainer="Remo Suppi <Remo.Suppi@uab.cat>"
LABEL version="1.0.0"
LABEL description="Aplicació de prova per a pipeline CD/CI local"
LABEL cicd.tool="Jenkins+Terraform+Ansible"
