# Vehicle Desk v2 – Saachi Logistics (Multi-Branch + GitHub Pages + Supabase)

Ek hi `index.html`: login ke baad role aur assigned branch dekh kar page badalta hai.

## Roles & Multi-Branch Security
- **entry** login (Branch-locked):
  - Har entry user ko Admin apni branch (`MAIN`, `NAGPUR`, `MUMBAI`, etc.) assign karta hai.
  - Entry user ko **sirf apni branch ka naam, apni branch ke drivers/trips**, aur apni **aaj (IST) ki entries** dikhti hain.
  - Tap-based **Driver Cards** + 3 quick modes (**Vehicle IN + DRS**, **Only Vehicle IN**, **1-Tap Mark ABSENT**) + **1-Tap Mark Vehicle OUT** / **All Delivered** / **Update** (`schema_v2.sql` RPCs ke through).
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

1. **Supabase SQL Editor** kholo → `New query` → **`schema_v2.sql`** paste karke **Run** dabao.
   - *(Purana `schema.sql` dobara mat chalana; sirf `schema_v2.sql` chalana hai.)*
2. **GitHub** par `vehicle-desk` repo mein updated **`index.html`** (aur chaho to `schema_v2.sql`, `schema.sql`, `README.md`) upload karke **Commit changes** karo.
3. Live site par `Ctrl+F5` refresh karo.
4. **Branches & Logins set karo:**
   - Admin login → **Settings → Branch Manager** → `+ Add Branch` (e.g. `NAGPUR`, `MUMBAI`) → har branch ke alag drivers aur trips add karo.
   - **Users** tab mein har entry login ke saamne uski **Assigned Branch** chuno.
5. **Testing ke baad Demo Data Clean karna:**
   - **Entry tab → `🧹 Clear Test Data`** ya **Settings → Test / Demo Data Cleanup** se test branch/date ki entries ya saari test entries 1 click mein delete karke live shuru kar sakte ho.
