-- 083：維修模式（主人 12月1日）。開咗之後，唔係管理員就乜都讀唔到、寫唔到（所有 REST／RPC 請求喺伺服器度擋），網站顯示「維修中」。
--   開：update public.site_maint set on_ = true, updated_at = now() where id = 1;
--   閂（重開網站）：update public.site_maint set on_ = false, updated_at = now() where id = 1;
--   管理員亦可以喺網站維修頁／審計頁撳掣開閂。
--   登入（auth）唔受影響，所以管理員照登入得；service_role（Ko-fi webhook 等）唔受影響。
create table if not exists public.site_maint (
  id int primary key check (id = 1),
  on_ boolean not null default false,
  msg text,
  updated_at timestamptz not null default now()
);
insert into public.site_maint (id, on_) values (1, false) on conflict (id) do nothing;
alter table public.site_maint enable row level security;
drop policy if exists "read maint" on public.site_maint;
create policy "read maint" on public.site_maint for select to anon, authenticated using (true);
drop policy if exists "admins set maint" on public.site_maint;
create policy "admins set maint" on public.site_maint for update to authenticated using (public.is_admin()) with check (public.is_admin());
revoke all on public.site_maint from anon, authenticated;
grant select on public.site_maint to anon, authenticated;
grant update (on_, msg, updated_at) on public.site_maint to authenticated;

drop trigger if exists audit on public.site_maint;
create trigger audit after insert or update or delete on public.site_maint for each row execute function public.audit_trg();

-- 每個 PostgREST 請求之前行：維修中＋唔係管理員＝拒絕（淨係放行讀維修狀態同自己 admins 嗰行）
create or replace function public.maint_gate() returns void
language plpgsql stable security invoker set search_path = public
as $$
declare p text;
begin
  if current_user not in ('anon', 'authenticated') then return; end if;
  if not coalesce((select on_ from public.site_maint where id = 1), false) then return; end if;
  p := coalesce(current_setting('request.path', true), '');
  if p in ('/site_maint', '/admins') then return; end if;
  if public.is_admin() then return; end if;
  raise exception '網站維修中' using errcode = '42501', hint = 'maintenance';
end $$;
grant execute on function public.maint_gate() to anon, authenticated;

alter role authenticator set pgrst.db_pre_request = 'public.maint_gate';
notify pgrst, 'reload config';

select '083 completed';
