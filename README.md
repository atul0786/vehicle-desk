# Vehicle Desk v2 – Saachi Logistics (Multi-Branch + GitHub Pages + Supabase)

Ek hi `index.html`: login ke baad role aur assigned branch dekh kar page badalta hai.

## Roles & Multi-Branch Security
- **entry** login (Branch-locked):
  - **Quick Entry:** Tap-based Driver Cards + 3 quick modes (**Vehicle IN + DRS**, **Only Vehicle IN**, **1-Tap Mark ABSENT**) + **1-Tap Mark Vehicle OUT** / **All Delivered** / **Update** (sirf apni aaj ki entries par).
  - **Branch Dashboard:** Sirf apni assigned branch ke **Date-wise**, **Month-wise**, **Driver-wise**, **User-wise**, **Trip/Status** filtered reports aur CSV export (`schema_v3.sql` ke baad saari past dates dikhti hain; doosri branches aur edit/delete strictly blocked rehte hain).
- **admin** login (All Branches Control):
  - Top bar mein **Branch Switcher** (`All Branches` ya specific branch).
  - **Dashboard:** Branch-wise comparison table, Live Fleet Status, 14-day SVG trend chart, Animated Ring Gauge & KPIs.
  - **Entry:** Quick Mode + Multi-select checkboxes (`Delete Selected`) + **Clear Test Data** cleanup tool.
  - **Working Hours:** AM / PM / Overtime stacked chart + Fix OUT.
  - **Official Report:** Branch & Date wise Print / Save PDF A4 Landscape sheet.
  - **Reports:** Day-wise (`SUN` highlight), Month-wise, Trip-wise, Driver × Day Matrix.
  - **Settings:** Global rules, **Branch Manager** (har branch ke alag drivers/trips), CSV/JSON download, aur **Go-Live Reset / Test Data Cleanup**.
  - **Users:** User ka Name, **Assigned Branch**, aur Role (`entry` / `admin`) set karne ka panel.

---

## Upgrade from v1 to v2 (Agar pehle se setup chal raha hai)

1. **Supabase SQL Editor** kholo → `New query` → **`schema_v2.sql`** (aur agar entry user ko apni branch ke saare purane din ke reports chahiye to **`schema_v3.sql`** bhi) paste karke **Run** dabao.
   - *(Purana `schema.sql` dobara mat chalana; sirf `schema_v2.sql` chalana hai.)*
2. **In-App User Creation enable karo (1-time, 30 sec — bina CLI ke):**
   - Supabase Dashboard → **Edge Functions** → **Deploy a new function** → **Via Editor**.
   - Function name: **`manage-users`**
   - File `supabase/functions/manage-users/index.ts` ka code paste karke **Deploy function** dabao.
   - Function ki **Details / Settings** mein **Verify JWT with legacy secret** ko **OFF** karo (function andar khud JWT aur `admin` role verify karti hai, isse `sb_publishable_` keys aur CORS bina error chalte hain).
   - Ab Admin ko kabhi Supabase kholne ki zaroorat nahi — **Users** tab se hi naye branch logins banenge, password reset honge aur delete honge!
3. **GitHub** par `vehicle-desk` repo mein updated **`index.html`** upload karke **Commit changes** karo.
4. Live site par `Ctrl+F5` refresh karo.
5. **Branches & Logins set karo:**
   - Admin login → **Settings → Branch Manager** → `+ Add Branch` (e.g. `NAGPUR`, `MUMBAI`) → har branch ke alag drivers aur trips add karo.
   - **Users** tab mein seedha **Create New Branch User** form se naya Mumbai/Nagpur user banao (ya existing user ka **Assigned Branch** change karo).
6. **Testing ke baad Demo Data Clean karna:**
   - **Entry tab → `🧹 Clear Test Data`** ya **Settings → Test / Demo Data Cleanup** se test branch/date ki entries ya saari test entries 1 click mein delete karke live shuru kar sakte ho.
