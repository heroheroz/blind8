-- 091：入門測試升級恭喜（站長 2026-12-05）：考入門測試升到新級數就記低，走馬燈出 3 日「恭喜 X 晉升入室」
create table if not exists public.gate_promos (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users on delete cascade,
  lv int not null,
  at timestamptz not null default now());
create index if not exists gate_promos_at on public.gate_promos (at desc);
alter table public.gate_promos enable row level security;
revoke all on public.gate_promos from anon, authenticated;

create or replace function public.gate_grade(p_id uuid) returns jsonb
language plpgsql security definer set search_path to 'public' as $function$
declare t gate_tests; c int; n int; p int; old int; nw int;
begin
  select * into t from gate_tests where id = p_id;
  if t.id is null then return null; end if;
  if t.done is null then
    old := lv_of(t.user_id);
    n := coalesce(array_length(t.qids, 1), 0);
    select count(*) into c from unnest(t.qids) q join quiz_key k on k.qid = q
      where (t.picks ->> q) is not null and (t.picks ->> q)::int = k.ans;
    update gate_tests set done = least(now(), ends + interval '2 minutes'), correct = c, total = n where id = p_id returning * into t;
    p := case when n > 0 then round(100.0 * c / n) else 0 end;
    insert into gate_level as g (user_id, pct, at) values (t.user_id, p, now())
      on conflict (user_id) do update set pct = greatest(g.pct, excluded.pct), at = case when excluded.pct > g.pct then now() else g.at end;
    nw := lv_of(t.user_id);
    if nw > old and nw < 100 then insert into gate_promos (user_id, lv) values (t.user_id, nw); end if;
  end if;
  return jsonb_build_object('correct', t.correct, 'total', t.total,
    'pct', case when t.total > 0 then round(100.0 * t.correct / t.total) else 0 end);
end $function$;

-- 走馬燈用：過去 3 日升級嘅人（每人取最新一次），唔計管理員同隱藏排行榜嘅人
create or replace function public.gate_promos_recent() returns table (name text, title text, lv int, at timestamptz)
language sql stable security definer set search_path to 'public' as $$
  select (select left(btrim(v), 30) from unnest(array[au.raw_user_meta_data->>'full_name', au.raw_user_meta_data->>'name']) with ordinality x(v, o)
          where v is not null and btrim(v) <> '' and v !~ '@' order by o limit 1),
         coalesce((select ut.title from user_titles ut where ut.user_id = p.user_id), '師兄'), p.lv, p.at
  from (select distinct on (user_id) * from gate_promos where at > now() - interval '3 days' order by user_id, at desc) p
  join auth.users au on au.id = p.user_id
  where not exists (select 1 from admins a where a.user_id = p.user_id)
    and not exists (select 1 from quiz_hidden h where h.user_id = p.user_id)
  order by p.lv desc, p.at
$$;
grant execute on function public.gate_promos_recent() to anon, authenticated;

-- 補返 091 之前（12-04 起）考到嘅：入門測試級數高過小測驗同支持者級數先當係考試升級
insert into public.gate_promos (user_id, lv, at)
select g.user_id, gate_lv(g.pct), g.at from gate_level g
where g.at > now() - interval '3 days' and gate_lv(g.pct) > 0 and g.ovr is null
  and not exists (select 1 from admins a where a.user_id = g.user_id)
  and gate_lv(g.pct) > gate_lv(coalesce(g.qbest, 0))
  and gate_lv(g.pct) > case when exists (select 1 from supporters s where s.user_id = g.user_id and s.status = 'approved' and s.created_at < '2026-12-04 16:00+00') then 60
                            when exists (select 1 from supporters s where s.user_id = g.user_id and s.status = 'approved') then 40 else 0 end
  and not exists (select 1 from public.gate_promos x where x.user_id = g.user_id);
