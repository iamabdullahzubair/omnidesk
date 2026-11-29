# ========================================================
# OmniDesk - All-in-One Single Docker Container
# Runs PostgreSQL + Node.js Backend + Nginx/React Frontend
# ========================================================
FROM node:24-bookworm-slim

# Prevent interactive prompts during apt install
ENV DEBIAN_FRONTEND=noninteractive

# 1. Install PostgreSQL, Nginx, curl, and essential tools
RUN apt-get update && apt-get install -y --no-install-recommends \
    postgresql \
    postgresql-contrib \
    nginx \
    curl \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# 2. Build Frontend
WORKDIR /tmp/frontend
COPY frontend/package*.json ./
RUN npm install
COPY frontend/ ./
RUN npm run build && \
    mkdir -p /var/www/html && \
    cp -r dist/* /var/www/html/ && \
    rm -rf /tmp/frontend

# 3. Configure Nginx
COPY docker-allinone-nginx.conf /etc/nginx/sites-available/default
RUN rm -f /etc/nginx/sites-enabled/default && \
    ln -s /etc/nginx/sites-available/default /etc/nginx/sites-enabled/default

# 4. Setup Backend
WORKDIR /app/backend
COPY backend/package*.json ./
RUN npm install
COPY backend/ ./

# 5. Setup Entrypoint Script
COPY docker-entrypoint-allinone.sh /app/entrypoint.sh
RUN sed -i 's/\r$//' /app/entrypoint.sh && chmod +x /app/entrypoint.sh

# 6. Non-secret default Environment Variables
# Pass secrets (JWT_SECRET, DATABASE_URL, AGENT_INITIAL_PASSWORD, CLIENT_URL, etc.)
# at runtime via ECS Task Definition / Secrets Manager or `docker run --env-file .env`.
ENV PORT=5000 \
    NODE_ENV=production \
    JWT_EXPIRES_IN=7d

# Expose Frontend (5173), Backend (5000), and PostgreSQL (5432)
EXPOSE 5173 5000 5432

ENTRYPOINT ["/bin/bash", "/app/entrypoint.sh"]
