# LetsTalk v7 — Live Backend Setup (Hindi)

v7 me asli chat hai: do phone ke beech real-time message (text + photo).
Demo mode (v6) waisa ka waisa hai — Live alag se ☁️ button se khulta hai.

## Kya naya hai v7 me
- ☁️ Live Chat: Supabase backend se judi asli chat
- Email OTP login (asli — email par 6-digit code aata hai)
- 1-1 chat: dusre phone ka user dhoondho, message bhejo, turant pahunche
- Photo bhejna (Supabase Storage se)
- ✓✓ = message server par pahunch gaya

## Abhi kya nahi hai (saaf-saaf)
- Blue tick (padha gaya) — agle version me
- Group / Channel / Status Live me nahi — abhi demo me hi hain
- Phone (SMS) OTP — baad me Twilio se judhega; abhi email OTP hai
- P2P calls — backend ke baad ka kadam (Phase 2 ka asal kaam)

## Setup — Sandeep ke kadam

### Kadam 1 — Supabase project banao (~10 min)
1. **supabase.com** kholo → Sign Up / Login
2. **New Project** → naam: `letstalk`
3. Database password banao aur **kahin surakshit likh lo** (chat me mat bhejna)
4. Region: **Singapore** ya Mumbai ke sabse paas wala
5. Project banne me 2–3 minute lagenge

### Kadam 2 — SQL chalao (ek hi baar)
1. Supabase dashboard me **SQL Editor** kholo
2. `letstalk-v7-supabase-schema.sql` wali poori file ka text copy karke paste karo
3. **RUN** dabao — "Success" aana chahiye
4. Isse sab ban jaata hai: 7 tables + suraksha niyam (RLS) + Realtime + 3 Storage buckets

### Kadam 3 — Email login check karo
1. Dashboard me **Authentication → Providers** kholo
2. **Email** ON hona chahiye (naye project me pehle se ON hota hai)

### Kadam 4 — URL + key copy karo
1. Dashboard me **Settings → API** kholo
2. **Project URL** copy karo (https://xxxx.supabase.co)
3. **Publishable / anon key** copy karo (lambi wali key)
4. ⚠️ **service_role (secret) key KABHI app me mat daalo** — wo master chaabhi hai

### Kadam 5 — App me jodo
1. `LetsTalk-v7.html` kholo (browser me)
2. **☁️** button dabao (upar, ya login screen par)
3. URL + anon key paste karo → **Connect karo**
4. Naam + email likho → **OTP bhejo** → email par aaya 6-digit code likho → **Verify & Login**

### Kadam 6 — 2 phone test
1. Dusre phone se bhi aise hi Live login karo (dusri email se)
2. Pehle phone par "Nayi chat shuru karo" me dusra user dikhega → tap karo
3. Message bhejo — dusre phone par turant aana chahiye
4. Photo bhi bhej kar dekho

## GitHub / Netlify deploy (baad me)
- `LetsTalk-v7.html` ko GitHub repo me **`index.html`** naam se upload karo
- Netlify khud deploy karega — live link sabke liye ek hi hoga
