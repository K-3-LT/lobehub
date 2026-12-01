-- topics.last_message_at: denormalized newest live-message `updated_at`, so the topic list orders
-- by COALESCE(last_message_at, updated_at) instead of a correlated `messages` subquery evaluated
-- for every topic of the agent before the top-N sort (30s for a 5.9k-topic agent on production).
-- The column is nullable and filled forward by the message write paths; historical rows stay
-- NULL until their next message write, and NULL falls back to updated_at.
-- Only a nullable column without a default: a metadata-level change. drizzle runs every pending
-- migration in one transaction, so a plain CREATE INDEX here would hold the ADD COLUMN lock on
-- topics for the whole index build. The list indexes come in the next migration (0236), created
-- CONCURRENTLY by hand first.
ALTER TABLE "topics" ADD COLUMN IF NOT EXISTS "last_message_at" timestamp with time zone;
