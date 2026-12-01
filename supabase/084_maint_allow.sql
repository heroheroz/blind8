-- 084：維修期間有貢獻嘅人照入得（主人 12月1日）。maint_allow 名單（管理員喺網站加／刪），開頭由已確認嘅支持者（有戶口）填入。
create table if not exists public.maint_allow (
  user_id uuid primary key references auth.users(id) on delete cascade,
  note text,
  added_at timestamptz not null default now()
);
alter table public.maint_allow enable row level security;
drop policy if exists "admins manage maint_allow" on public.maint_allow;
create policy "admins manage maint_allow" on public.maint_allow for all to authenticated using (public.is_admin()) with check (public.is_admin());
grant select, insert, update, delete on public.maint_allow to authenticated;
drop trigger if exists audit on public.maint_allow;
create trigger audit after insert or update or delete on public.maint_allow for each row execute function public.audit_trg();
insert into public.maint_allow (user_id, note)
  select s.user_id, '支持者：' || string_agg(distinct s.name, ', ') from public.supporters s
  where s.status = 'approved' and s.user_id is not null group by s.user_id
  on conflict (user_id) do nothing;
create or replace function public.maint_ok() returns boolean
language sql stable security definer set search_path = public
as $$ select public.is_admin() or exists (select 1 from public.maint_allow where user_id = auth.uid()) $$;
grant execute on function public.maint_ok() to anon, authenticated;
create or replace function public.maint_gate() returns void
language plpgsql stable security invoker set search_path = public
as $$
declare p text;
begin
  if current_user not in ('anon', 'authenticated') then return; end if;
  if not coalesce((select on_ from public.site_maint where id = 1), false) then return; end if;
  p := coalesce(current_setting('request.path', true), '');
  if p in ('/site_maint', '/admins', '/rpc/maint_ok') then return; end if;
  if public.maint_ok() then return; end if;
  raise exception '網站維修中' using errcode = '42501', hint = 'maintenance';
end $$;
notify pgrst, 'reload schema';
select '084 completed';
