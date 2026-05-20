# 80 — Frontend Init

Read AGENTS.md first and follow strictly.

## Feature
Frontend SPA scaffold.

## Sub-Feature / Component
Vite + React 19 + TypeScript 5 strict; Tailwind v4; shadcn CLI; React Router v7 data mode; TanStack Query; Zustand; React Hook Form + Zod; ESLint + Prettier.

## Pre-requisites
- Completed: 01

## Implementation Steps
1. `pnpm create vite@latest frontend --template react-ts`.
2. Install deps:
   - `react-router@7`, `@tanstack/react-query`, `zustand`, `react-hook-form`, `zod`, `@hookform/resolvers`.
   - `tailwindcss@4`, `@tailwindcss/vite`.
   - `@supabase/supabase-js`.
   - `axios` for API client.
3. `pnpm dlx shadcn-ui@latest init` — choose New York, neutral palette, CSS variables.
4. Install initial shadcn components via prompt 82.
5. Tailwind v4 config via `@tailwindcss/vite` plugin + `index.css` `@import "tailwindcss"`.
6. ESLint + Prettier with Tailwind plugin.
7. `vite.config.ts` env handling (`VITE_*` only on client).
8. TS strict mode + path alias `@/*`.
9. Add `frontend/.env.example` with `VITE_API_BASE_URL`, `VITE_SUPABASE_URL`, `VITE_SUPABASE_ANON_KEY`, `VITE_RAZORPAY_KEY_ID`.

## Files to Create / Modify
- `frontend/package.json`
- `frontend/vite.config.ts`
- `frontend/tsconfig.json`
- `frontend/index.html`
- `frontend/src/main.tsx`
- `frontend/src/App.tsx`
- `frontend/src/index.css`
- `frontend/.env.example`

## Testing
- **Manual**: `pnpm dev` boots; `localhost:5173` shows hello world.

## Done When
- [ ] Vite boots.
- [ ] Tailwind v4 works (utility class applied visually).
- [ ] TanStack Query devtools mount.
- [ ] Zustand example store works.
- [ ] Path alias `@/` resolves.
