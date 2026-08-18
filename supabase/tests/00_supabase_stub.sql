-- Minimal stand-ins for the Supabase platform objects the migration expects.
create role anon nologin;
create role authenticated nologin;
create role service_role nologin;
create schema if not exists auth;
create or replace function auth.uid() returns uuid
  language sql stable as $$
  select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid
$$;
grant usage on schema auth to authenticated, anon;
grant usage on schema public to authenticated, anon;
create publication supabase_realtime;
