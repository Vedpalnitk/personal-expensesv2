# syntax=docker/dockerfile:1.6

# Base image used across stages
FROM node:20-alpine AS base
WORKDIR /app
ENV NODE_ENV=production
RUN apk add --no-cache libc6-compat openssl

# Install dependencies (cached)
FROM base AS deps
ENV NEXT_TELEMETRY_DISABLED=1
COPY package*.json ./
RUN npm ci

# Build application
FROM base AS builder
ENV NEXT_TELEMETRY_DISABLED=1
COPY --from=deps /app/node_modules ./node_modules
COPY . .
# Generate Prisma client for linux-musl and build Next.js
RUN npx prisma generate
RUN npm run build
# Trim dev dependencies for runtime
RUN npm prune --omit=dev

# Production runner
FROM base AS runner
ENV NODE_ENV=production \
    NEXT_TELEMETRY_DISABLED=1 \
    PORT=5112
WORKDIR /app
RUN addgroup -g 1001 nodejs && adduser -S -u 1001 -G nodejs nextuser
COPY --from=builder /app/.next/standalone ./
COPY --from=builder /app/.next/static ./.next/static
COPY --from=builder /app/public ./public
COPY --from=builder /app/prisma ./prisma
COPY --from=builder /app/src/generated ./src/generated
USER nextuser
EXPOSE 5112
CMD ["node", "server.js"]
