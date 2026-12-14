# Vehicle Desk v2 – Saachi Logistics (GitHub Pages + Supabase)

Ek hi `index.html`: login ke baad role dekh kar interface badalta hai.
- **entry** login:
  - Tap-based **Driver Cards** + 3 quick modes (**Vehicle IN + DRS**, **Only Vehicle IN**, **1-Tap Mark ABSENT**).
  - **1-Tap Mark Vehicle OUT**, **All Delivered**, aur apni aaj (IST) ki entries update karne ki facility (`schema_v2.sql` ke safe RPC functions ke through).
  - Pichli dates, delete, reports ya doosre users ka data blocked rehta hai (Supabase RLS).
- **admin** login:
  - **Dashboard:** Animated KPIs + ring gauge, Live Fleet Status (kaun gaadi abhi bahar hai), 14-day SVG trend chart, Driver leaderboard.
  - **Entry:** Quick Mode + All-Dates Searchable Table (Edit, All Delivered, Mark OUT, Delete).
  - **Working Hours:** AM / PM / Overtime KPIs + Visual Stacked Bar Chart + Daily/Monthly/Detail tables + Fix OUT.
  - **Official Report:** Print / Save PDF ready A4 Landscape Saachi Logistics daily report.
  - **Reports:** Day-wise (Sunday tag), Month-wise (MoM change), Trip-wise, aur Driver × Day Attendance Matrix.
  - **Exceptions:** Filterable queue with direct Resolve / Fix OUT actions.
  - **Settings & Users:** Driver/Trip chip manager, 1-click CSV & JSON download, User display names & role management.

---

## Upgrade from v1 to v2 (Agar pehle se setup chal raha hai)

1. **Supabase SQL Editor** kholo → `New query` → **`schema_v2.sql`** paste karke **Run** dabao.
   - *(Purana `schema.sql` dobara mat chalana; sirf `schema_v2.sql` chalana hai.)*
2. **GitHub** par `vehicle-desk` repo mein nayi **`index.html`** (aur chaho to `schema_v2.sql`, `schema.sql`, `README.md`) upload karke **Commit changes** karo.
3. 1–2 minute baad apni live site refresh (`Ctrl+F5`) karke test karo.

---

## Fresh Setup (Naye project ke liye)

1. **Supabase:**
   - `supabase.com` → New project (`South Asia (Mumbai)`).
   - SQL Editor → **`schema.sql`** poora paste karke Run karo.
   - Authentication → Sign In / Providers → Email ON rakho, **"Allow new users to sign up" OFF**, "Confirm email" OFF.
   - Authentication → Users → Add user (Auto Confirm tick) — ek admin aur ek/zyada entry logins.
   - SQL Editor: `update public.profiles set role='admin' where email='APNA-EMAIL';`
2. **index.html:**
   - Script ke upar `SB_URL` aur `SB_KEY` (publishable/anon key — kabhi `service_role` / `secret` key nahi) set karo.
3. **GitHub Pages:**
   - Public repo mein `index.html` aur `.nojekyll` root mein upload karo.
   - Settings → Pages → Deploy from branch → `main` / `/ (root)` → Save.
