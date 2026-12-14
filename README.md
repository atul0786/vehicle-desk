# Vehicle Desk – GitHub + Supabase setup

Ek hi `index.html`: login ke baad role dekh kar page badalta hai.
- **entry** login: sirf "New entry" form. Apni aaj ki entries dekh sakta hai. Edit/delete/reports nahi.
- **admin** login: Dashboard, Entry (edit/delete), Working hours, Reports, Exceptions, Settings, Users.

Security Supabase RLS se hai (`schema.sql`), page chhupane se nahi. Entry user database se bhi report/data nahi nikal sakta.

## 1. Supabase (free)
1. supabase.com → New project.
2. SQL Editor → `schema.sql` poora paste karke Run.
3. Authentication → Sign In / Providers → Email: **"Allow new users to sign up" OFF** (zaroori) aur "Confirm email" OFF.
4. Authentication → Users → Add user (email + password): ek apna (admin), ek entry wale ka.
5. SQL Editor: `update public.profiles set role='admin' where email='APNA-EMAIL';`
6. Project Settings → API → **Project URL** aur **anon public key** copy karo. (service_role key kabhi page me mat daalna.)

## 2. index.html me config
Script ke upar `SB_URL` aur `SB_KEY` badlo.

## 3. GitHub Pages
```
cd vehicle-desk
git init && git add . && git commit -m "Vehicle Desk"
git branch -M main
git remote add origin https://github.com/<user>/<repo>.git
git push -u origin main
```
Repo → Settings → Pages → Deploy from branch → `main` / root. Link: `https://<user>.github.io/<repo>/`

Naya entry user: Supabase me Add user → default role `entry`. Admin banana ho to Users tab me role badlo.
Entry user ko pichli date ki entry edit karni ho to admin se karwao (admin sab edit kar sakta hai).
