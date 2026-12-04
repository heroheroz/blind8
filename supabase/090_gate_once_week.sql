-- 090 解鎖測驗每星期只可以考 1 次（唔可以重考），星期一 00:00 香港時間重置（站長 2026-12-05）
update public.gate_cfg set per_week = 1 where id = 1;
alter table public.gate_cfg alter column per_week set default 1;
select '090 completed';
