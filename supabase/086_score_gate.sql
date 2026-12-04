-- 086 按測驗分數開放功能（主人 2026-12-04）
-- 級數：0 / 40 / 60 / 75（管理員 = 100）
-- 分數來源（取最高）：解鎖測驗、小測驗（做過 30 題或以上用總答啱率）、支持者（已批、有戶口）= 40
-- 管理員可以手動定級數（ovr），蓋過上面全部（用嚟收返亂用嘅人權限）

create table if not exists public.gate_cfg (
  id int primary key default 1 check (id = 1),
  n int not null default 30,           -- 每次幾多題
  mins int not null default 30,        -- 限時（分鐘）
  cool_days int not null default 14,   -- 考完幾多日先可以再考
  min_age_days int not null default 7, -- 開戶幾多日先考得
  quiz_min int not null default 30     -- 小測驗做咗幾多題先計分
);
insert into public.gate_cfg (id) values (1) on conflict do nothing;

create table if not exists public.gate_level (
  user_id uuid primary key references auth.users on delete cascade,
  pct int not null default 0,      -- 解鎖測驗最高分（%）
  at timestamptz,                  -- 最高分嗰次幾時
  ovr int,                         -- 管理員手動定嘅級數（null = 冇）
  ovr_by uuid, ovr_at timestamptz
);

create table if not exists public.gate_tests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users on delete cascade,
  qids text[] not null,
  picks jsonb not null default '{}'::jsonb,
  started timestamptz not null default now(),
  ends timestamptz not null,
  done timestamptz,
  correct int, total int
);
create index if not exists gate_tests_user on public.gate_tests (user_id, started desc);

-- 題庫（quiz.json 入面有嘅題；case 題附四柱，因為低級數睇唔到命例）
create table if not exists public.gate_bank (
  qid text primary key,
  sex smallint,
  pil jsonb
);

-- 鎖住嘅內容（課堂、摘要、口訣、計法說明等），need = 要幾多級
create table if not exists public.gate_text (
  k text primary key,
  need int not null,
  body text not null,
  at timestamptz not null default now()
);

alter table public.gate_cfg enable row level security;
alter table public.gate_level enable row level security;
alter table public.gate_tests enable row level security;
alter table public.gate_bank enable row level security;
alter table public.gate_text enable row level security;
revoke all on public.gate_cfg, public.gate_level, public.gate_tests, public.gate_bank, public.gate_text from anon, authenticated;

create or replace function public.gate_lv(p numeric) returns int language sql immutable as $$
  select case when p >= 75 then 75 when p >= 60 then 60 when p >= 40 then 40 else 0 end $$;  -- 主人 12-04：40／60／75

-- 小測驗總答啱率（做咗 quiz_min 題或以上先計，否則 null）
create or replace function public.gate_quiz_pct(uid uuid) returns int
language sql stable security definer set search_path to 'public' as $$
  select case when count(*) >= (select quiz_min from gate_cfg where id = 1)
    then round(100.0 * count(*) filter (where correct) / count(*))::int end
  from quiz_answers where user_id = uid $$;

create or replace function public.lv_of(uid uuid) returns int
language plpgsql stable security definer set search_path to 'public' as $$
declare o int; t int; q int; s int;
begin
  if uid is null then return 0; end if;
  if exists (select 1 from admins where user_id = uid) then return 100; end if;
  select ovr, pct into o, t from gate_level where user_id = uid;
  if o is not null then return o; end if;
  q := gate_quiz_pct(uid);
  s := case when exists (select 1 from supporters where user_id = uid and status = 'approved') then 40 else 0 end;
  return greatest(gate_lv(coalesce(t, 0)), gate_lv(coalesce(q, 0)), s);
end $$;

create or replace function public.my_level() returns int
language sql stable security definer set search_path to 'public' as $$ select public.lv_of(auth.uid()) $$;
revoke all on function public.lv_of(uuid) from public, anon, authenticated;
revoke all on function public.gate_quiz_pct(uuid) from public, anon, authenticated;
grant execute on function public.my_level() to anon, authenticated;

-- 未交卷但過咗時間：用已經揀咗嘅答案計分
create or replace function public.gate_grade(p_id uuid) returns jsonb
language plpgsql security definer set search_path to 'public' as $$
declare t gate_tests; c int; n int; p int;
begin
  select * into t from gate_tests where id = p_id;
  if t.id is null then return null; end if;
  if t.done is null then
    n := coalesce(array_length(t.qids, 1), 0);
    select count(*) into c from unnest(t.qids) q join quiz_key k on k.qid = q
      where (t.picks ->> q) is not null and (t.picks ->> q)::int = k.ans;
    update gate_tests set done = least(now(), ends + interval '2 minutes'), correct = c, total = n where id = p_id returning * into t;
    p := case when n > 0 then round(100.0 * c / n) else 0 end;
    insert into gate_level as g (user_id, pct, at) values (t.user_id, p, now())
      on conflict (user_id) do update set pct = greatest(g.pct, excluded.pct), at = case when excluded.pct > g.pct then now() else g.at end;
  end if;
  return jsonb_build_object('correct', t.correct, 'total', t.total,
    'pct', case when t.total > 0 then round(100.0 * t.correct / t.total) else 0 end);
end $$;
revoke all on function public.gate_grade(uuid) from public, anon, authenticated;

create or replace function public.gate_my() returns jsonb
language plpgsql security definer set search_path to 'public' as $$
declare u uuid := auth.uid(); cf gate_cfg; g gate_level; o gate_tests; last gate_tests; age timestamptz; r jsonb;
begin
  select * into cf from gate_cfg where id = 1;
  if u is null then return jsonb_build_object('lv', 0, 'login', false, 'n', cf.n, 'mins', cf.mins); end if;
  -- 過咗時間未交卷嘅，自動計分
  perform gate_grade(id) from gate_tests where user_id = u and done is null and ends < now();
  select * into g from gate_level where user_id = u;
  select * into o from gate_tests where user_id = u and done is null and ends >= now() order by started desc limit 1;
  select * into last from gate_tests where user_id = u and done is not null order by done desc limit 1;
  select created_at into age from auth.users where id = u;
  r := jsonb_build_object('lv', lv_of(u), 'login', true, 'admin', exists (select 1 from admins where user_id = u),
    'pct', coalesce(g.pct, 0), 'ovr', g.ovr, 'quiz', gate_quiz_pct(u),
    'sup', exists (select 1 from supporters where user_id = u and status = 'approved'),
    'n', cf.n, 'mins', cf.mins, 'cool', cf.cool_days, 'quiz_min', cf.quiz_min,
    'last', case when last.id is null then null else jsonb_build_object('done', last.done, 'correct', last.correct, 'total', last.total) end,
    'next', case when last.id is not null then (date_trunc('week', last.done at time zone 'Asia/Hong_Kong') + interval '7 days') at time zone 'Asia/Hong_Kong' end,  -- 每星期一次（星期一 00:00 香港時間重置，主人 12-04）
    'young', case when age > now() - make_interval(days => cf.min_age_days) then age + make_interval(days => cf.min_age_days) end);
  if o.id is not null then
    r := r || jsonb_build_object('open', jsonb_build_object('id', o.id, 'ends', o.ends, 'picks', o.picks,
      'q', (select jsonb_agg(jsonb_build_object('id', x.q, 'sex', b.sex, 'pil', b.pil) order by x.i) from unnest(o.qids) with ordinality x(q, i) left join gate_bank b on b.qid = x.q)));
  end if;
  return r;
end $$;
grant execute on function public.gate_my() to anon, authenticated;

create or replace function public.gate_start() returns jsonb
language plpgsql security definer set search_path to 'public' as $$
declare u uuid := auth.uid(); cf gate_cfg; m jsonb; q text[];
begin
  if u is null then return jsonb_build_object('err', 'login'); end if;
  select * into cf from gate_cfg where id = 1;
  m := gate_my();
  if m ? 'open' then return m; end if;
  if (m ->> 'young') is not null and not (m ->> 'admin')::boolean then return m || jsonb_build_object('err', 'young'); end if;
  if (m ->> 'next') is not null and (m ->> 'next')::timestamptz > now() and not (m ->> 'admin')::boolean then return m || jsonb_build_object('err', 'cool'); end if;
  select array_agg(qid) into q from (select b.qid from gate_bank b join quiz_key k on k.qid = b.qid order by random() limit cf.n) s;
  if q is null then return m || jsonb_build_object('err', 'bank'); end if;
  insert into gate_tests (user_id, qids, ends) values (u, q, now() + make_interval(mins => cf.mins));
  return gate_my();
end $$;
grant execute on function public.gate_start() to authenticated;

-- 逐題記低答案（唔話啱唔啱）
create or replace function public.gate_pick(p_id uuid, p_qid text, p_pick int) returns boolean
language plpgsql security definer set search_path to 'public' as $$
begin
  update gate_tests set picks = picks || jsonb_build_object(p_qid, p_pick)
    where id = p_id and user_id = auth.uid() and done is null and ends + interval '1 minute' >= now()
      and p_qid = any (qids) and p_pick between 0 and 3;
  return found;
end $$;
grant execute on function public.gate_pick(uuid, text, int) to authenticated;

create or replace function public.gate_submit(p_id uuid) returns jsonb
language plpgsql security definer set search_path to 'public' as $$
declare r jsonb;
begin
  if not exists (select 1 from gate_tests where id = p_id and user_id = auth.uid()) then return null; end if;
  r := gate_grade(p_id);
  return r || jsonb_build_object('my', gate_my());
end $$;
grant execute on function public.gate_submit(uuid) to authenticated;

-- 鎖住嘅內容：夠級數先攞到
create or replace function public.gate_get(p_keys text[]) returns table (k text, body text)
language sql stable security definer set search_path to 'public' as $$
  select t.k, t.body from gate_text t where t.k = any (p_keys) and t.need <= public.my_level() $$;
grant execute on function public.gate_get(text[]) to anon, authenticated;

-- 管理員：睇晒所有人級數、手動定級數
create or replace function public.gate_admin_list() returns jsonb
language plpgsql stable security definer set search_path to 'public' as $$
begin
  if not is_admin() then return null; end if;
  return (select jsonb_agg(x order by x.lv desc, x.name) from (
    select a.id, coalesce(a.raw_user_meta_data ->> 'full_name', a.raw_user_meta_data ->> 'name', split_part(a.email, '@', 1)) as name,
      lv_of(a.id) lv, g.pct, g.ovr, gate_quiz_pct(a.id) quiz,
      exists (select 1 from supporters s where s.user_id = a.id and s.status = 'approved') sup,
      (select count(*) from gate_tests t where t.user_id = a.id and t.done is not null) tests
    from auth.users a left join gate_level g on g.user_id = a.id) x);
end $$;
grant execute on function public.gate_admin_list() to authenticated;

create or replace function public.gate_admin_set(p_uid uuid, p_lv int) returns boolean
language plpgsql security definer set search_path to 'public' as $$
begin
  if not is_admin() then return false; end if;
  if p_lv is not null and p_lv not in (0, 40, 60, 75) then return false; end if;
  insert into gate_level as g (user_id, ovr, ovr_by, ovr_at) values (p_uid, p_lv, auth.uid(), now())
    on conflict (user_id) do update set ovr = excluded.ovr, ovr_by = excluded.ovr_by, ovr_at = excluded.ovr_at;
  return true;
end $$;
grant execute on function public.gate_admin_set(uuid, int) to authenticated;

-- 管理員：清走等候期（畀佢即刻再考）
create or replace function public.gate_admin_retake(p_uid uuid) returns boolean
language plpgsql security definer set search_path to 'public' as $$
begin
  if not is_admin() then return false; end if;
  update gate_tests set done = done - interval '400 days' where user_id = p_uid and done is not null;
  return true;
end $$;
grant execute on function public.gate_admin_retake(uuid) to authenticated;

-- 命例：40% 先睇到公開命例（自己嘅同管理員照舊）
alter policy "read cases" on public.cases using ((((not private) and (select public.my_level()) >= 40)) or (owner = auth.uid()) or is_admin());
create or replace function public.can_see_case(cid uuid) returns boolean
language sql stable security definer set search_path to 'public' as $$
  select exists (select 1 from public.cases c where c.id = cid and (((not c.private) and public.my_level() >= 40) or c.owner = auth.uid() or public.is_admin())) $$;

-- 主人 12-04 18:18：每星期考兩次（星期一 00:00 香港時間重置）；30 日內抽過嘅題唔再抽
alter table public.gate_cfg add column if not exists per_week int not null default 2;
create or replace function public.gate_my() returns jsonb
language plpgsql security definer set search_path to 'public' as $$
declare u uuid := auth.uid(); cf gate_cfg; g gate_level; o gate_tests; last gate_tests; age timestamptz; r jsonb; wk timestamptz; used int;
begin
  select * into cf from gate_cfg where id = 1;
  if u is null then return jsonb_build_object('lv', 0, 'login', false, 'n', cf.n, 'mins', cf.mins, 'per_week', cf.per_week); end if;
  perform gate_grade(id) from gate_tests where user_id = u and done is null and ends < now();
  select * into g from gate_level where user_id = u;
  select * into o from gate_tests where user_id = u and done is null and ends >= now() order by started desc limit 1;
  select * into last from gate_tests where user_id = u and done is not null order by done desc limit 1;
  select created_at into age from auth.users where id = u;
  -- 每星期（星期一 00:00 香港時間起）可以考 per_week 次（主人 12-04：兩次）
  wk := date_trunc('week', now() at time zone 'Asia/Hong_Kong') at time zone 'Asia/Hong_Kong';
  select count(*) into used from gate_tests where user_id = u and started >= wk;
  r := jsonb_build_object('lv', lv_of(u), 'login', true, 'admin', exists (select 1 from admins where user_id = u),
    'pct', coalesce(g.pct, 0), 'ovr', g.ovr, 'quiz', gate_quiz_pct(u),
    'sup', exists (select 1 from supporters where user_id = u and status = 'approved'),
    'n', cf.n, 'mins', cf.mins, 'per_week', cf.per_week, 'used', used, 'left', greatest(0, cf.per_week - used), 'quiz_min', cf.quiz_min,
    'last', case when last.id is null then null else jsonb_build_object('done', last.done, 'correct', last.correct, 'total', last.total) end,
    'next', case when used >= cf.per_week then wk + interval '7 days' end,
    'young', case when age > now() - make_interval(days => cf.min_age_days) then age + make_interval(days => cf.min_age_days) end);
  if o.id is not null then
    r := r || jsonb_build_object('open', jsonb_build_object('id', o.id, 'ends', o.ends, 'picks', o.picks,
      'q', (select jsonb_agg(jsonb_build_object('id', x.q, 'sex', b.sex, 'pil', b.pil) order by x.i) from unnest(o.qids) with ordinality x(q, i) left join gate_bank b on b.qid = x.q)));
  end if;
  return r;
end $$;

create or replace function public.gate_start() returns jsonb
language plpgsql security definer set search_path to 'public' as $$
declare u uuid := auth.uid(); cf gate_cfg; m jsonb; q text[]; adm boolean;
begin
  if u is null then return jsonb_build_object('err', 'login'); end if;
  select * into cf from gate_cfg where id = 1;
  m := gate_my();
  if m ? 'open' then return m; end if;
  adm := (m ->> 'admin')::boolean;
  if (m ->> 'young') is not null and not adm then return m || jsonb_build_object('err', 'young'); end if;
  if (m ->> 'left')::int <= 0 and not adm then return m || jsonb_build_object('err', 'cool'); end if;
  -- 30 日內抽過嘅題唔再抽（唔夠先用返）
  select array_agg(qid) into q from (
    select b.qid from gate_bank b join quiz_key k on k.qid = b.qid
    order by (b.qid in (select unnest(t.qids) from gate_tests t where t.user_id = u and t.started > now() - interval '30 days')), random()
    limit cf.n) s;
  if q is null then return m || jsonb_build_object('err', 'bank'); end if;
  insert into gate_tests (user_id, qids, ends) values (u, q, now() + make_interval(mins => cf.mins));
  return gate_my();
end $$;

create or replace function public.gate_admin_retake(p_uid uuid) returns boolean
language plpgsql security definer set search_path to 'public' as $$
begin
  if not is_admin() then return false; end if;
  update gate_tests set started = started - interval '400 days' where user_id = p_uid and started > now() - interval '8 days';
  return true;
end $$;

-- 主人 12-04 18:24：限時 45 分鐘、唔使開戶滿 7 日
update public.gate_cfg set mins = 45, min_age_days = 0 where id = 1;
-- 主人 12-04 18:24：限時 45 分鐘、唔使開戶滿 7 日
update public.gate_cfg set mins = 45, min_age_days = 0 where id = 1;
-- 主人 12-04 18:30：12月5日（香港）之前支持嘅支持者 60%，之後 40%
create or replace function public.lv_of(uid uuid) returns int
language plpgsql stable security definer set search_path to 'public' as $$
declare o int; t int; q int; s int;
begin
  if uid is null then return 0; end if;
  if exists (select 1 from admins where user_id = uid) then return 100; end if;
  select ovr, pct into o, t from gate_level where user_id = uid;
  if o is not null then return o; end if;
  q := gate_quiz_pct(uid);
  s := case when exists (select 1 from supporters where user_id = uid and status = 'approved' and created_at < '2026-12-04 16:00+00') then 60
            when exists (select 1 from supporters where user_id = uid and status = 'approved') then 40 else 0 end;
  return greatest(gate_lv(coalesce(t, 0)), gate_lv(coalesce(q, 0)), s);
end $$;
-- 主人 12-04 18:36：小測驗要做夠 50 題先計
update public.gate_cfg set quiz_min = 50 where id = 1;
select '086 completed' as status;
