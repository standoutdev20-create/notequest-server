# syntax=docker/dockerfile:1
# Express API (notequest-backend). Build context: this folder.

# ---- deps: production dependencies only, from the lockfile ----
FROM node:22-alpine AS deps
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --omit=dev --ignore-scripts && npm cache clean --force

# ---- runtime ----
FROM node:22-alpine AS runner
WORKDIR /app
ENV NODE_ENV=production \
    PORT=5050 \
    UPLOAD_DIR=/app/data/uploads
COPY --from=deps /app/node_modules ./node_modules
COPY --chown=node:node package.json ./
COPY --chown=node:node src ./src
COPY --chown=node:node scripts ./scripts
# Uploads live on a persistent volume (see docker-compose.yml), owned by the non-root user.
RUN mkdir -p /app/data/uploads && chown -R node:node /app/data
USER node
EXPOSE 5050
HEALTHCHECK --interval=30s --timeout=5s --start-period=20s --retries=3 \
  CMD wget -qO- http://127.0.0.1:5050/api/health >/dev/null || exit 1
CMD ["node", "src/server.js"]
