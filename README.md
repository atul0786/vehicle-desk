# Vehicle Desk v5 – Saachi Logistics (Multi-Branch + GitHub Pages + Supabase)

Ek hi `index.html`: login ke baad role aur assigned branch dekh kar page badalta hai.

## Roles & Multi-Branch Security (v4 Register Workflow)
- **entry** login (Branch-locked):
  - **Quick Entry (Any-Date Register Mode):** Upar **Entry Date** picker (`Today`, `Yesterday`, ya koi bhi pichhli date) se manual register ke hisaab se subah pichhle din ki saari entries & updates ek saath chadha sakte ho (apni branch ki past dates edit karna bhi allowed hai; Delete sirf `admin` ke liye hai).
  - **Alag Vehicle IN/OUT + Reading Bar:** Driver select karne par `Selected` line mein hi **Vehicle No**, **Vehicle IN Time + IN Reading**, **Vehicle OUT Time + OUT Reading**, aur **Absent / Present** button dikhta hai (`vehicle_logs` table).
  - **Pure DRS Form:** DRS add/update karte waqt Vehicle IN/OUT ki zaroorat nahi — ek vehicle par 50+ DRS add aur update kar sakte ho. Driver tile par assigned vehicle number dikhega; Vehicle No field mein branch ke saved numbers suggestions ke roop mein milenge, aur custom number type bhi kar sakte ho.
  - **Trip Selection:** Nayi date/driver ke liye pehle sirf Trip-1 dikhega. Us trip par DRS save karne ke baad **Next Trip** button se agla trip (Trip-2, phir Trip-3) khol sakte hain. Saved trips screen par rehte hain, completed trips mark/count hote hain, aur progress branch/date/driver ke hisaab se alag hota hai. Visible trips ko manually select karke DRS add ki ja sakti hai.
  - **Driver vs All Tabs:** Right panel mein default **Selected Driver** ki DRS dikhti hai, aur **All** tab mein us date ki poori branch ki entries.
  - **Branch Dashboard:** Sirf apni assigned branch ke **Date-wise**, **Month-wise**, **Driver-wise**, **User-wise**, Hours/KM/Attendance aur CSV reports. Doosri branches aur `Delete` strictly blocked rehte hain.
  - **Branch Setup:** Apni branch ke liye driver + vehicle number aur naye trips add kar sakte hain. Entry users existing drivers/trips ko edit ya delete nahi kar sakte; offices ko add, rename aur remove kar sakte hain.
  - **Branch Offices:** Apni branch ke office drop-off options add, rename aur remove kar sakte hain. Office par drop kiya gaya DRS fully delivered count hota hai; rename/delete karne par purane DRS ka saved office label nahi badalta.
- **admin** login (All Branches Control):
  - Top bar mein **Branch Switcher** (`All Branches` ya specific branch).
  - **Dashboard:** Branch-wise comparison table, Live Fleet Status, 14-day SVG trend chart, Animated Ring Gauge & KPIs.
  - **Entry:** Quick Mode + Multi-select checkboxes (`Delete Selected`) + **Clear Test Data** cleanup tool.
  - **Hours, KM & Attendance:** AM / PM / Overtime, Odometer KM Run (`OUT Reading - IN Reading`), Attendance (`Present`/`Absent`/`OUT Pending`) aur Fix IN/OUT/Reading modal.
  - **Official Report:** Branch & Date wise Print / Save PDF A4 Landscape sheet (2 tables: Vehicle Attendance & Readings + DRS Dispatch).
  - **Reports:** Day-wise (`SUN` highlight), Month-wise, Trip-wise, Driver × Day Matrix.
  - **Settings:** Global rules, **Branch Manager** (har branch ke drivers + **Vehicle Number / Gadi No**, trips aur offices; bulk format `NAME | VEHICLE_NO`), CSV/JSON download, aur **Go-Live Reset / Test Data Cleanup**.
  - **Users:** User ka Name, **Assigned Branch**, Role (`entry` / `admin`), direct create, password reset aur delete.

---

## Upgrade to v5 (Agar pehle se v4 setup chal raha hai)

1. **Supabase SQL Editor** kholo → `New query` → **`schema_v5.sql`** paste karke **Run** dabao.
   - Isse branch-wise office lists aur office management RPC banenge. Purane `GB OFFICE` DRS ka delivered CN/ART total ke barabar migrate hoga. Purane office labels entries mein waise hi rahenge.
   - *(Agar v4 abhi tak apply nahi kiya hai, pehle `schema_v4.sql` run karo. Bilkul naye project mein sirf updated **`schema.sql`** chalana hai.)*
2. **GitHub** par `vehicle-desk` repo mein updated **`index.html`** aur naya **`schema_v5.sql`** upload karke **Commit changes** karo.
3. Live site par `Ctrl+F5` refresh karo.
4. Entry users **Branch Setup → Offices** se apni branch ke offices manage karenge. Admin **Settings → Branch Manager → Offices** mein selected branch manage kar sakta hai.
5. **In-App User Creation enable karo (1-time, agar pehle nahi kiya):**
   - Supabase Dashboard → **Edge Functions** → **Deploy a new function** → **Via Editor**.
   - Function name: **`manage-users`** (`supabase/functions/manage-users/index.ts` paste karke Deploy dabao).
   - **Details / Settings** mein **Verify JWT with legacy secret** ko **OFF** karo.
6. **Drivers + Vehicle Numbers & Logins set karo:**
   - Admin login → **Settings → Branch Manager** → har driver ke saath uska **Vehicle Number** save karo (naya driver add karte waqt ya existing driver pill ke `🚗` icon se).
   - **Users** tab mein branch logins manage karo aur **Clear Test Data** / **Wipe ALL Entries** se demo data clean karke live shuru karo.
