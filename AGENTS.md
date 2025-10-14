# Repository Guidelines

## Project Structure & Module Organization
- Root app: `app/` (Next.js 15 + TypeScript).
- Routes/UI: `app/app` (pages, layouts, `api/*/route.ts`).
- UI + shared: `app/components/`.
- Backend libs: `app/lib/` (storage adapters, utils, OpenAI client).
- Data: `app/prisma/` (schema, migrations). Seeding in `app/scripts/`.
- Runtime storage: `uploads/` (created at runtime; served via `/api/files/*`).
- Path alias: import from `@/*` (see `app/tsconfig.json`).

## Build, Test, and Development Commands
Run all commands from `app/`:
- `yarn install`: install dependencies.
- `yarn dev`: start local dev server at `http://localhost:3000`.
- `yarn build` / `yarn start`: production build and start.
- `yarn lint`: ESLint (Next config).
- `yarn test`: run Vitest test suite (jsdom).
- Prisma: `npx prisma generate`, `npx prisma db push`, `npx prisma db seed`.

## Coding Style & Naming Conventions
- TypeScript (strict) with 2‑space indentation.
- File names: kebab‑case (e.g., `dashboard-header.tsx`, `route.test.ts`).
- React components: PascalCase exports; hooks prefixed with `use*`.
- API routes: `app/app/api/<feature>/route.ts`.
- Imports: prefer `@/` alias over relative paths.
- Linting: ESLint (Next) + Prettier plugin; fix before PRs.

## Testing Guidelines
- Framework: Vitest + jsdom (`app/vitest.config.ts`).
- Location: co‑locate tests in `__tests__` next to code.
- Naming: `*.test.ts` (e.g., `app/app/api/upload/__tests__/route.test.ts`).
- Scope: prioritize API handlers, storage adapters, and edge cases.
- Run: `yarn test` locally and ensure it passes.

## Commit & Pull Request Guidelines
- Commits: follow Conventional Commits (`feat:`, `fix:`, `test:`, `chore:`) as used in history.
- PRs must include: concise description, linked issues, screenshots/GIFs for UI, notes for DB/env changes, and updated tests.
- Pre‑merge checklist: `yarn lint && yarn test`, run Prisma commands if schema changed.

## Security & Configuration Tips
- Required env vars: `DATABASE_URL`, `OPENAI_API_KEY` (use `.env.local`; never commit secrets).
- Optional: `LLM_MODEL` (default `gpt-5-main`), `GPT5_VERBOSITY` and `GPT5_REASONING` (`low|medium|high`).
- Ensure `uploads/` is writable; files are served via API only.
- Validate inputs and prefer parameterized queries via Prisma.
