-- 085：維修名單自動加：支持者一確認（有戶口），自動加入 maint_allow（主人 12月1日）。
create or replace function public.maint_allow_sup() returns trigger
language plpgsql security definer set search_path = public
as $$
begin
  if new.status = 'approved' and new.user_id is not null then
    insert into public.maint_allow (user_id, note) values (new.user_id, '支持者：' || coalesce(new.name, ''))
    on conflict (user_id) do nothing;
  end if;
  return new;
end $$;
drop trigger if exists maint_allow_sup on public.supporters;
create trigger maint_allow_sup after insert or update of status, user_id on public.supporters
  for each row execute function public.maint_allow_sup();
select '085 completed';
