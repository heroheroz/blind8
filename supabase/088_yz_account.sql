-- 088：元運地支跟帳戶記（站長 2026-12-04「跟帳戶」）
alter table public.gate_level add column if not exists yz jsonb;
create or replace function public.yz_set(p jsonb) returns boolean
language plpgsql security definer set search_path = public as $$
declare u uuid := auth.uid();
begin
  if u is null or p is null or jsonb_typeof(p) <> 'object' or length(p::text) > 2000 then return false; end if;
  insert into gate_level(user_id, pct, yz) values (u, 0, p)
  on conflict (user_id) do update set yz = excluded.yz;
  return true;
end $$;
revoke all on function public.yz_set(jsonb) from public, anon;
grant execute on function public.yz_set(jsonb) to authenticated;
-- gate_my 回傳加 'yz', g.yz（喺 'quiz_min' 後面）
do $$ begin
execute replace(pg_get_functiondef('public.gate_my'::regproc), $a$'quiz_min', cf.quiz_min,$a$, $a$'quiz_min', cf.quiz_min, 'yz', g.yz,$a$);
end $$;
select '088 completed';
