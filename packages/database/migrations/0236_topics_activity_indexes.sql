-- Topic list indexes on COALESCE(last_message_at, updated_at), the column added in 0235: equality
-- on scope + agent, then `favorite DESC, activity DESC` read off the index so the LIMIT stops after
-- one page. One partial index per scope (personal / workspace).
-- Create them on production with CREATE INDEX CONCURRENTLY before this migration ships, so this
-- no-ops there: drizzle runs a migration inside a transaction, where CONCURRENTLY is not allowed
-- and a plain CREATE INDEX would block writes to topics for the whole build. Small databases
-- (self-hosted, preview, tests) just build them here.
-- Production order, since both indexes read last_message_at:
--   1. ALTER TABLE "topics" ADD COLUMN IF NOT EXISTS "last_message_at" timestamp with time zone;
--   2. CREATE INDEX CONCURRENTLY IF NOT EXISTS ... (the two statements below, with CONCURRENTLY);
--   3. check both are valid (`SELECT indexrelid::regclass, indisvalid FROM pg_index WHERE
--      indexrelid::regclass::text LIKE 'topics_%_activity_idx'`); drop and rebuild any invalid one,
--      because IF NOT EXISTS would otherwise keep it;
--   4. ship 0235 and 0236.
CREATE INDEX IF NOT EXISTS "topics_user_id_agent_id_activity_idx" ON "topics" USING btree ("user_id","agent_id","favorite",COALESCE("last_message_at", "updated_at")) WHERE "topics"."workspace_id" IS NULL AND "topics"."is_deleted" IS NOT TRUE;--> statement-breakpoint
CREATE INDEX IF NOT EXISTS "topics_workspace_id_agent_id_activity_idx" ON "topics" USING btree ("workspace_id","agent_id","favorite",COALESCE("last_message_at", "updated_at")) WHERE "topics"."workspace_id" IS NOT NULL AND "topics"."is_deleted" IS NOT TRUE;
