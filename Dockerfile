FROM node:24-alpine AS base
RUN corepack enable && corepack prepare pnpm@latest --activate
ENV PNPM_HOME="/pnpm"
ENV PATH="$PNPM_HOME:$PATH"
WORKDIR /app
COPY package.json pnpm-lock.yaml ./

FROM base AS dev
RUN --mount=type=cache,id=pnpm,target=/pnpm/store pnpm install --frozen-lockfile
COPY . .
CMD ["pnpm", "dev", "--host"]

FROM base AS builder
RUN --mount=type=cache,id=pnpm,target=/pnpm/store pnpm install --frozen-lockfile
COPY . .
RUN pnpm run sync
RUN pnpm run build
RUN pnpm prune --production

FROM node:24-alpine AS prod
WORKDIR /app
COPY --from=builder /app/build build/
COPY --from=builder /app/node_modules node_modules/
COPY package.json .
COPY drizzle.config.ts .
COPY ./src/lib/server/db ./src/lib/server/db
COPY ./src/lib/server/crypto.ts ./src/lib/server/crypto.ts
ENV NODE_ENV=production
CMD ["node", "build"]
