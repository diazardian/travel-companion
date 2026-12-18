FROM oven/bun:1.2.5-alpine

WORKDIR /app

COPY package.json bun.lock ./
RUN bun install --frozen-lockfile

COPY . .

EXPOSE 3001

CMD ["sh", "-c", "bun --bun ./node_modules/.bin/drizzle-kit push --force && bun src/db/seed/run.ts && bun src/index.ts"]
