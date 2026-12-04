-- 087：小測驗計嘅級數唔會跌（站長 2026-12-04「No 跌級」）
-- gate_level.qbest 記住小測驗（答滿 quiz_min 題）去過嘅最高正確率；每次答題觸發更新；lv_of 用最高嗰個
alter table public.gate_level add column if not exists qbest int;

create or replace function public.gate_qbest_trg() returns trigger
language plpgsql security definer set search_path = public as $$
declare q int;
begin
  q := gate_quiz_pct(new.user_id);
  if q is not null then
    insert into gate_level(user_id, pct, qbest) values (new.user_id, 0, q)
    on conflict (user_id) do update set qbest = greatest(coalesce(gate_level.qbest, 0), excluded.qbest);
  end if;
  return null;
end $$;

drop trigger if exists gate_qbest on public.quiz_answers;
create trigger gate_qbest after insert or update on public.quiz_answers
  for each row execute function public.gate_qbest_trg();

-- 而家已經夠 50 題嘅，先記低
insert into public.gate_level(user_id, pct, qbest)
select u, 0, public.gate_quiz_pct(u) from (select distinct user_id u from public.quiz_answers) x
where public.gate_quiz_pct(u) is not null
on conflict (user_id) do update set qbest = greatest(coalesce(gate_level.qbest, 0), excluded.qbest);

create or replace function public.lv_of(uid uuid)
 returns integer language plpgsql stable security definer set search_path to 'public' as $function$
declare o int; t int; q int; qb int; s int;
begin
  if uid is null then return 0; end if;
  if exists (select 1 from admins where user_id = uid) then return 100; end if;
  select ovr, pct, qbest into o, t, qb from gate_level where user_id = uid;
  if o is not null then return o; end if;
  q := gate_quiz_pct(uid);
  -- 支持者：12月5日（香港）之前支持嘅 60%（規則之前已經支持，站長 12-04），之後嘅 40%
  s := case when exists (select 1 from supporters where user_id = uid and status = 'approved' and created_at < '2026-12-04 16:00+00') then 60
            when exists (select 1 from supporters where user_id = uid and status = 'approved') then 40 else 0 end;
  return greatest(gate_lv(coalesce(t, 0)), gate_lv(greatest(coalesce(q, 0), coalesce(qb, 0))), s);
end $function$;

select '087 completed';
