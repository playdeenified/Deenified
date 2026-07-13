-- STEP 1: run this alone first (adds the new category to the enum).
-- Postgres can't add an enum value and use it in the same transaction,
-- so run this by itself, then run insert_questions.sql.
alter type quiz_category add value if not exists 'names_of_allah';
