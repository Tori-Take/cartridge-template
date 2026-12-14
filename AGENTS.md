# AI Agent Instructions

→ See `CLAUDE.md` for the canonical AppHarbor cartridge development guide.

This file exists for AI agents that look for `AGENTS.md` by convention.
The content is intentionally short — please read CLAUDE.md for full details.

## TL;DR

This is an AppHarbor cartridge. Five rules to remember:

1. All tables need `organization_id` column
2. All queries filter by organization_id
3. Server Actions call `requireApp(slug, 'cartridge-id')` first
4. Schema is idempotent (`CREATE IF NOT EXISTS`)
5. Table locks: `REVOKE ALL ... FROM anon, authenticated` then GRANT only what is needed; read = same org (`organization_id IN (SELECT organization_id FROM profiles WHERE id = auth.uid())`, never `auth.jwt()`), write = own rows only (`created_by = auth.uid()`). Never `FOR ALL` same-org. See `db/schema.sql`

Imports: `@/sdk`, `react`, `next/*`, relative, npm.
Forbidden: `@/lib/*`, `@/components/*`, `@/app/*`.

Reference: github.com/Tori-Take/cart-patrol-navi
