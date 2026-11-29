# 盲派八字排盤

A single-page 盲派八字 chart: four pillars, 大運/流年/流月/流日, 元運, 三桓 and 命宮, with 招感, 粘連 and 啟動 drawn by the school's rules. Everything runs in the browser.

Live site: https://heroheroz.github.io/blind8/

## 命例 list

The left sidebar keeps 命例 (name, birth data, notes, tags, 準/唔準 votes). With `config.js` empty, each visitor's 命例 stay in their own browser and can be moved with 匯出/匯入.

To share 命例 with every visitor, with sign-in:

1. Create a free project at https://supabase.com.
2. In its SQL Editor, run `supabase/schema.sql`, then `supabase/002_update.sql`, `supabase/003_guestbook.sql` (留言版) and `supabase/004_event_votes.sql` (事件投票).
3. Under Authentication → URL Configuration, set Site URL to `https://heroheroz.github.io/blind8/`.
4. Copy the Project URL and the anon public key (Project Settings → API) into `config.js`.
5. Sign up on the website, confirm the email, then run the last line of `schema.sql` with your email to make yourself admin.

Everyone can read 命例. Signed-in users can add 命例, vote and add notes, and edit the 命例 they added. Only admins can delete 命例, delete tags in use, or edit other people's 命例.

### Google, Facebook and Discord sign-in

Each provider needs an app on its own site; paste its ID and secret into Supabase → Authentication → Sign In / Providers, and turn the provider on. Use this callback (redirect) URL in every provider app:

`https://tuphvsxtqwasotnviwlb.supabase.co/auth/v1/callback`

- Google: https://console.cloud.google.com → APIs & Services → Credentials → Create OAuth client ID (Web application). Fill in the OAuth consent screen first.
- Facebook: https://developers.facebook.com → My Apps → Create app → add Facebook Login → Settings → Valid OAuth Redirect URIs.
- Discord: https://discord.com/developers/applications → New Application → OAuth2 → Redirects.

Also add `https://heroheroz.github.io/blind8/` under Supabase → Authentication → URL Configuration → Redirect URLs. A provider that is not turned on shows an error after its button is clicked.

## Backup

`.github/workflows/backup.yml` runs every Monday (and on demand from the Actions tab). It reads the shared 命例 and 留言版 with the public key and commits them to `backup/`: `cases.csv` uses the website's export format, so it can be brought back with 匯入; `cases.json` and `guestbook.json` keep everything.

## 計法測試同校準規則（Tom，2026-11-10）

所有計法測試、校準、版本比較（元神斷滅門檻、做大功、最強五行觸犯、主導力、神煞等），**只用標籤有 `隱師命例` 或者 `夏仲奇老師命例` 嘅命例**：呢兩組時辰有老師驗證，八字比較可靠。正例同反例（例如同一批人平常日子）都要喺呢兩組入面揀，其他命例一律唔用。每個測試結果要寫明用咗幾多個命例（n）。
名入面有「未驗證時間」嘅命例（老師自己都未落實時辰，例如周佩賢），測試一律唔用。以老師講同畫面（投影片）為準。
標籤有 `盲派日記`（由 WinCalendar 盲派萬年曆日記自動同步嘅用家私人命例）或者 `公眾資料庫`（WinCalendar 公眾人物資料庫）嘅命例，計法測試、校準、大數據分析一律唔用，就算同時有老師標籤都要排除。

用家自己嘅命例如果連結咗 WinCalendar，入面會有帶 `dz` 欄嘅事件（喺日記加、自動寫返入嚟嘅人生大事）。呢啲事件同樣唔用嚟做計法測試、校準、大數據分析；命例原有、冇 `dz` 嘅事件照用。
