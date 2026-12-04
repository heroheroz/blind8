-- 089：解鎖測驗抽題 4 淺 : 4 中 : 2 深、優先抽小測驗未答過嘅題；小測驗升級只計計分題、用過任何錦囊嘅題唔計（站長 2026-12-05）
-- 題目深淺（quiz.json level）：1 淺、2 中、3 深。新題加入 quiz.json 時要更新呢個 function
create or replace function public.gate_qlv(p text) returns smallint language sql immutable set search_path to 'public' as $f$
  select case when p = any(string_to_array('0103f4be67 8820f57ecc f8be393a4b efba7ed3ce c1fafe0f88 76e09a9bea 1aca6b6e72 e07c09d294 81abd3ce88 3d997c96a2 91a504c595 3bc78a63cb fb266827aa 7bd3f76fd3 e5aa12b0f3 2291195242 a97577022d 970506259c f8719decd2 1d66584c47 f7ac6dca9e 1facd193b3 926a86bc0d 7c262b570d 9397aed026 748a6842ac 5f182cb782 2a80b14088 b7550a9fb2 8d35053112 763a6e4c61 3ef5c4b59a 1ff8a57f38 658b9e144f 0e50b945b1 e0020037e2 e48d6704ab ce1724628f 88c33ef049 4672aac69b 68c482d132 2ff6e3d793 2702bd7e82 39de30a959 a525f8c0b0 7e67dec951 7e7eb85606 9ff706b1e5 c48aeb4832 9713c71ee2 8ac3ab1d6e 4cce4f4384 80b005ee4e cd084bdae3 3e84bb4db2 8382421d26 8708836206 3750764c40 9e2b5448d4 9c6388be87 64434f367a c61bced78e a2576558a8 cb4ca28a49 205f18cbfa 23cdd41d6a e7099bfdd9 f453b12a3a b6d3347592 fe922bef7e 6dc5687e83 4e236071ca a3ee5505bb 1962096dbd 5856efda81 b0678fb2ba fec999fa06 3eaa928915 f44e8fa56d f621118692 b66de6c252 d15ee56e7e f972853ae4 f86d988234 245219c988 92d09b16a0 12f863930d c2043c448c ba5940aac0 5e739ca66e de7ce507ea fa26c93b3d 90968c7fd7 620dff7fb4 8b55322400 61e614474a 06add5a697 757e0ea36a f1be572b8c 10dc71d780 0e162d977b 3581673e46 15e38509c2 4b44f9f1c2 8c519086a9 08cabb1c00 680c210010 d01b9b9050 21924c055d 922c8b2c3c 546d17b973 875dd9dccb ac6c606c0b e74310c690 70e32730fc 1a91b6bf91 f451f08a8a d169ca4955 a0e4b92e65 50930420e4 f5b66b6059 6ad190011d 803894104a 0c6bf12992', ' ')) then 1::smallint
              when p = any(string_to_array('a4f2a09dc1 b782eb5e6a 170fb5baaf 5bc44322c6 1703956971 1275ec47f6 5db6dee6db 2412951f35 39219de178 a6f766fc80 f09b5f2f62 ac677ad506 95291a3293 32d702111f ae1ad1a82a 7bd8a9de4d dd7875e7ae 26b2d70cbe c5478276dd 5bb4edc38a 8f5d2945b8 88a9a16c15 0f0299c2ce 5d61d137fd f1bb5fc842 ccbdd1b5c4 4a5f8a98d9 4d634fd99a bc8368f1a2 9ff3798dad a55def9c99 bfcba6c350 1f8b146bd6 1d45816e08 cd7fd2d5dd 2d9508e994 6fc7032542 e32bcffb67 2d6184d923 99430a02dc 0d5bcee43b f8cf588cd2 f71485420a a56a6d1297 1b721fe81a de32420f0d 5245466aca b35f76b750 f332851611 eeec79edad 016758f5ce a0990e397c f0c6af9dbf 7e2153f901 230824fb16 13af128290 12ea408135 91cfc5f6b1 5c59a6b5de 111c0e4092 fad8f24d64 55b6980fec 140e1b73d3 4d35c780f2 73483617c1 950d9b976d 3ca1dc99a1 a95166736c 26de5dade9 c8c5a3b093 12fadea11e e0e5f7b66a 5a87693f28 e4955f26d6 c2e2ed9989 2e512c2b61 d124806d43 2d3dfc8ffc b06dd7514d b1044e7ec1 98dafbda2d d3a4815f47 5d453dbaba cf26bd5123 3398e70e92 9b76e535aa 72934f2dd0 be3ffd98d5 9bc1eaa8b3 c59ce96c98 87d28c28cc dee437b155 b6c65eb445 64f4859514 8ab0429c1b 59a02c9189 bb18236adb 554ff90cad 196f994b33 2e7d4b7ecf fe624b6319 f7dbdca038 eec5daee7f 07b97a6819 ce92831dcb 4d8c40e14b 1873c7dfec 7e67ac3306 f271c0f679 e2d0a5eefe ee00c9e523 a3e2ee8f5c 94efa1974d 6f1e61e7f1 8233554d9b 98990311bb 59b3757f68 d80cfe45a0 38fc025726 46ab9adc38 3e5959d7a6 9ac0aaa6af 7ecabee25c 5877b88aa4 85fa29b8e3 45a13f6062 24bc9d093b 77e25e1d04 f93a70b350 ad6fb0fb8e 98557dbd4c 56c7b3e8b6 dee3e3c636 4d243413ab 05355dd54f d94372a8aa 6d4b70bb2a fb9ad9121a 907697b227 f4a32c09b1 7a806231ae dd28496dca e8d5dc94c9 a9f238ec7b 7a93a26f37 71f6a7b31b 839fc59147 f301cecc1a 0f2e079cc0 7cdeb12b79 7a4b244fad e48f20f8b5 041ba17621', ' ')) then 3::smallint else 2::smallint end
$f$;

create or replace function public.gate_quiz_pct(uid uuid)
 returns integer language sql stable security definer set search_path to 'public' as $function$
  select case when count(*) >= (select quiz_min from gate_cfg where id = 1)
    then round(100.0 * count(*) filter (where a.correct) / count(*))::int end
  from quiz_answers a
  where a.user_id = uid and a.scored and coalesce(a.jn, 0) = 0
    and not exists (select 1 from jn_use j where j.user_id = uid and j.game = 'quiz' and j.qid = a.qid)
$function$;

create or replace function public.gate_start()
 returns jsonb language plpgsql security definer set search_path to 'public' as $function$
declare u uuid := auth.uid(); cf gate_cfg; m jsonb; q text[]; adm boolean; n1 int; n2 int;
begin
  if u is null then return jsonb_build_object('err', 'login'); end if;
  select * into cf from gate_cfg where id = 1;
  m := gate_my();
  if m ? 'open' then return m; end if;
  adm := (m ->> 'admin')::boolean;
  if (m ->> 'young') is not null and not adm then return m || jsonb_build_object('err', 'young'); end if;
  if (m ->> 'left')::int <= 0 and not adm then return m || jsonb_build_object('err', 'cool'); end if;
  n1 := round(cf.n * 0.4); n2 := round(cf.n * 0.4);
  with c as (
    select b.qid, gate_qlv(b.qid) lv,
      (b.qid in (select unnest(t.qids) from gate_tests t where t.user_id = u and t.started > now() - interval '30 days')) recent,
      exists (select 1 from quiz_answers a where a.user_id = u and a.qid = b.qid) seen,
      random() r
    from gate_bank b join quiz_key k on k.qid = b.qid),
  o as (select *, row_number() over (partition by lv order by recent, seen, r) rn from c),
  pk as (select qid, (rn > case lv when 1 then n1 when 2 then n2 else cf.n - n1 - n2 end) extra, recent, seen, r from o)
  select array_agg(qid) into q from (select qid from pk order by extra, recent, seen, r limit cf.n) s;
  if q is null then return m || jsonb_build_object('err', 'bank'); end if;
  insert into gate_tests (user_id, qids, ends) values (u, q, now() + make_interval(mins => cf.mins));
  return gate_my();
end $function$;

select '089 completed';
