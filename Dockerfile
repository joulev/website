# syntax=docker/dockerfile:1

FROM oven/bun:1.3.14 AS bun

FROM node:22-bookworm-slim AS base
WORKDIR /app
ENV NEXT_TELEMETRY_DISABLED=1

FROM base AS dependencies
COPY --from=bun /usr/local/bin/bun /usr/local/bin/bun
COPY package.json bun.lock ./
RUN bun install --frozen-lockfile

FROM dependencies AS builder
RUN apt-get update \
    && apt-get install -y --no-install-recommends git \
    && rm -rf /var/lib/apt/lists/*
COPY . .
# Paste individual KEY=value entries into Dokploy's Build-time Secrets field.
# These variables are available only during the build step.
RUN --mount=type=secret,id=PASSWORD,env=PASSWORD,required=true \
    --mount=type=secret,id=RESUME_URL,env=RESUME_URL,required=true \
    --mount=type=secret,id=GITHUB_TOKEN,env=GITHUB_TOKEN,required=true \
    --mount=type=secret,id=DATABASE_URL,env=DATABASE_URL,required=true \
    --mount=type=secret,id=R2_ACCOUNT_ID,env=R2_ACCOUNT_ID,required=true \
    --mount=type=secret,id=R2_ACCESS_KEY,env=R2_ACCESS_KEY,required=true \
    --mount=type=secret,id=R2_SECRET_ACCESS_KEY,env=R2_SECRET_ACCESS_KEY,required=true \
    --mount=type=secret,id=DISCORD_WEBHOOKS,env=DISCORD_WEBHOOKS \
    --mount=type=secret,id=OPENAI_API_KEY,env=OPENAI_API_KEY,required=true \
    --mount=type=secret,id=ANILIST_CLIENT_ID,env=ANILIST_CLIENT_ID,required=true \
    --mount=type=secret,id=ANILIST_CLIENT_SECRET,env=ANILIST_CLIENT_SECRET,required=true \
    --mount=type=secret,id=NEXTAUTH_SECRET,env=NEXTAUTH_SECRET,required=true \
    --mount=type=secret,id=NEXTAUTH_URL,env=NEXTAUTH_URL \
    --mount=type=secret,id=NEXT_PUBLIC_GOOGLE_MAPS_API_KEY,env=NEXT_PUBLIC_GOOGLE_MAPS_API_KEY,required=true \
    --mount=type=secret,id=NEXT_PUBLIC_VERCEL_GIT_COMMIT_SHA,env=NEXT_PUBLIC_VERCEL_GIT_COMMIT_SHA \
    bun run build

FROM base AS runner
ENV NODE_ENV=production \
    HOSTNAME=0.0.0.0 \
    PORT=3000

COPY --from=builder --chown=node:node /app/.next/standalone ./
COPY --from=builder --chown=node:node /app/.next/static ./.next/static
COPY --from=builder --chown=node:node /app/public ./public

USER node
EXPOSE 3000
CMD ["node", "server.js"]
