-- ============================================================
--  Моя ёлка достижений 2026 — таблица и правила доступа Supabase
--  Вставьте этот код в Supabase → SQL Editor → New query → Run
-- ============================================================

-- 1. Таблица достижений
create table if not exists public.achievements (
  id bigint generated always as identity primary key,
  name text not null check (char_length(btrim(name)) between 1 and 40),
  text text not null check (char_length(btrim(text)) between 1 and 300),
  delete_token text not null,
  created_at timestamptz not null default now()
);

-- 2. Доступ: читать и добавлять может любой посетитель сайта
alter table public.achievements enable row level security;

drop policy if exists "read all" on public.achievements;
create policy "read all" on public.achievements
  for select to anon, authenticated using (true);

drop policy if exists "insert any" on public.achievements;
create policy "insert any" on public.achievements
  for insert to anon, authenticated
  with check (
    char_length(btrim(name)) between 1 and 40
    and char_length(btrim(text)) between 1 and 300
  );

-- права: читать можно только открытые поля (секретный токен — нельзя),
-- добавлять — можно
revoke select on public.achievements from anon, authenticated;
grant select (id, name, text, created_at) on public.achievements to anon, authenticated;
grant insert on public.achievements to anon, authenticated;
grant usage on sequence public.achievements_id_seq to anon, authenticated;

-- 3. Удалить запись может только тот, у кого есть её секретный токен
create or replace function public.delete_achievement(p_id bigint, p_token text)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare removed int;
begin
  delete from public.achievements
   where id = p_id and delete_token = p_token;
  get diagnostics removed = row_count;
  return removed > 0;
end;
$$;

grant execute on function public.delete_achievement(bigint, text) to anon, authenticated;
