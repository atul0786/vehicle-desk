# Vehicle Desk v4 – Saachi Logistics (Multi-Branch + GitHub Pages + Supabase)

Ek hi `index.html`: login ke baad role aur assigned branch dekh kar page badalta hai.

## Roles & Multi-Branch Security (v4 Register Workflow)
- **entry** login (Branch-locked):
  - **Quick Entry (Any-Date Register Mode):** Upar **Entry Date** picker (`Today`, `Yesterday`, ya koi bhi pichhli date) se manual register ke hisaab se subah pichhle din ki saari entries & updates ek saath chadha sakte ho (apni branch ki past dates edit karna bhi allowed hai; Delete sirf `admin` ke liye hai).
  - **Alag Vehicle IN/OUT + Reading Bar:** Driver select karne par `Selected` line mein hi **Vehicle No**, **Vehicle IN Time + IN Reading**, **Vehicle OUT Time + OUT Reading**, aur **Absent / Present** button dikhta hai (`vehicle_logs` table).
  - **Pure DRS Form:** DRS add/update karte waqt Vehicle IN/OUT ki zaroorat nahi — ek vehicle par 50+ DRS add aur update kar sakte ho.
  - **Driver vs All Tabs:** Right panel mein default **Selected Driver** ki DRS dikhti hai, aur **All** tab mein us date ki poori branch ki entries.
  - **Branch Dashboard:** Sirf apni assigned branch ke **Date-wise**, **Month-wise**, **Driver-wise**, **User-wise**, Hours/KM/Attendance aur CSV reports. Doosri branches aur `Delete` strictly blocked rehte hain.
  - **Branch Setup:** Apni branch ke liye driver + vehicle number aur naye trips add kar sakte hain. Entry users existing branch setup ko edit ya delete nahi kar sakte.
- **admin** login (All Branches Control):
  - Top bar mein **Branch Switcher** (`All Branches` ya specific branch).
  - **Dashboard:** Branch-wise comparison table, Live Fleet Status, 14-day SVG trend chart, Animated Ring Gauge & KPIs.
  - **Entry:** Quick Mode + Multi-select checkboxes (`Delete Selected`) + **Clear Test Data** cleanup tool.
  - **Hours, KM & Attendance:** AM / PM / Overtime, Odometer KM Run (`OUT Reading - IN Reading`), Attendance (`Present`/`Absent`/`OUT Pending`) aur Fix IN/OUT/Reading modal.
  - **Official Report:** Branch & Date wise Print / Save PDF A4 Landscape sheet (2 tables: Vehicle Attendance & Readings + DRS Dispatch).
  - **Reports:** Day-wise (`SUN` highlight), Month-wise, Trip-wise, Driver × Day Matrix.
  - **Settings:** Global rules, **Branch Manager** (har branch ke drivers + **Vehicle Number / Gadi No** aur trips; bulk format `NAME | VEHICLE_NO`), CSV/JSON download, aur **Go-Live Reset / Test Data Cleanup**.
  - **Users:** User ka Name, **Assigned Branch**, Role (`entry` / `admin`), direct create, password reset aur delete.

---

## Upgrade to v4 (Agar pehle se setup chal raha hai)

1. **Supabase SQL Editor** kholo → `New query` → **`schema_v4.sql`** paste karke **Run** dabao.
   - *(Isse `branches.vehicles`, `vehicle_logs` table, apni branch ki past-date update permissions, aur entry users ke Branch Setup RPCs ban jayenge; purana IN/OUT/Absent data automatically backfill ho jayega. Bilkul naye project mein sirf **`schema.sql`** chalana hai.)*
2. **In-App User Creation enable karo (1-time, agar pehle nahi kiya):**
   - Supabase Dashboard → **Edge Functions** → **Deploy a new function** → **Via Editor**.
   - Function name: **`manage-users`** (`supabase/functions/manage-users/index.ts` paste karke Deploy dabao).
   - **Details / Settings** mein **Verify JWT with legacy secret** ko **OFF** karo.
3. **GitHub** par `vehicle-desk` repo mein updated **`index.html`** upload karke **Commit changes** karo.
4. Live site par `Ctrl+F5` refresh karo.
5. **Drivers + Vehicle Numbers & Logins set karo:**
   - Admin login → **Settings → Branch Manager** → har driver ke saath uska **Vehicle Number** save karo (naya driver add karte waqt ya existing driver pill ke `🚗` icon se).
   - **Users** tab mein branch logins manage karo aur **Clear Test Data** / **Wipe ALL Entries** se demo data clean karke live shuru karo.
