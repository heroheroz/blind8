-- 090：入門測試每週榜（站長 2026-12-05）：每星期（香港時間星期一 00:00 起）公佈
-- 頭 10 名出名同分數（每人取嗰星期最高一次），其他人只計人數同平均；唔計管理員同揀咗隱藏排行榜（quiz_hidden）嘅人
create or replace function public.gate_board(p_off int default 0) returns jsonb
language sql stable security definer set search_path to 'public' as $$
  with w as (
    select (date_trunc('week', now() at time zone 'Asia/Hong_Kong') - make_interval(days => 7 * greatest(0, least(p_off, 52)))) at time zone 'Asia/Hong_Kong' as f),
  t as (
    select t.user_id, t.correct, t.total, t.done,
           round(100.0 * t.correct / nullif(t.total, 0))::int as pct
    from gate_tests t, w
    where t.done is not null and t.total > 0 and t.started >= w.f and t.started < w.f + interval '7 days'
      and not exists (select 1 from admins a where a.user_id = t.user_id)
      and not exists (select 1 from quiz_hidden h where h.user_id = t.user_id)),
  b as (  -- 每人最高一次（同分揀早交卷嗰次）
    select distinct on (user_id) user_id, correct, total, pct, done,
           (select count(*) from t t2 where t2.user_id = t.user_id)::int as tries
    from t order by user_id, pct desc, done),
  r as (select b.*, rank() over (order by pct desc, correct desc)::int as rk from b),
  nm as (
    select r.*, (select left(btrim(v), 30) from unnest(array[au.raw_user_meta_data->>'full_name', au.raw_user_meta_data->>'name']) with ordinality x(v, o)
                 where v is not null and btrim(v) <> '' and v !~ '@' order by o limit 1) as name,
           coalesce((select ut.title from user_titles ut where ut.user_id = r.user_id), '師兄') as title
    from r left join auth.users au on au.id = r.user_id)
  select jsonb_build_object(
    'from', (select f from w), 'to', (select f + interval '7 days' from w),
    'takers', (select count(*) from b), 'tests', (select count(*) from t),
    'avg', (select round(avg(pct))::int from b),
    'top', coalesce((select jsonb_agg(jsonb_build_object('rk', rk, 'name', coalesce(name, '無名氏'), 'title', title, 'pct', pct,
                       'correct', correct, 'total', total, 'tries', tries, 'me', user_id = auth.uid()) order by rk, done)
                     from nm where rk <= 10), '[]'::jsonb),
    'me', (select jsonb_build_object('rk', rk, 'pct', pct) from r where user_id = auth.uid()))
$$;
grant execute on function public.gate_board(int) to anon, authenticated;
select '090 completed' as status;
