-- ============================================================
-- LetsTalk — Supabase (Postgres) Schema — Production-intent
-- ============================================================
-- HINDI ME SAMJHAYA GAYA HAR TABLE (1 line me):
--   profiles      -> har user ki profile (naam, photo, personal/business)
--   chats         -> har baatcheet ka kamra (1-1 chat, group, ya channel)
--   chat_members  -> kaun kis chat me hai, aur uska role (admin/member)
--   messages      -> har message (text, photo, document, voice, poll)
--   statuses      -> 24 ghante wali status (apne aap expire hoti hai)
--
-- KAISE CHALAYEIN: Supabase dashboard -> SQL Editor -> ye poori file
-- paste karke RUN. Pehle Supabase Auth me phone/email login ON karein.
-- ZAROORI: app me sirf "publishable / anon" key lagegi. "service_role"
-- (secret) key KABHI app ya GitHub me nahi daalni.
-- ============================================================

create extension if not exists "pgcrypto";

-- ------------------------------------------------------------
-- profiles — har user ki profile; id = Supabase Auth ki user id
-- ------------------------------------------------------------
create table if not exists public.profiles (
  id           uuid primary key references auth.users(id) on delete cascade,
  phone        text unique,
  name         text not null default '',
  about        text default '',
  avatar_url   text default '',
  account_type text not null default 'personal'
               check (account_type in ('personal','business')),
  -- Business fields (sirf business account par bharte hain)
  business_name     text default '',
  business_category text default '',
  business_hours    text default '',
  business_address  text default '',
  business_email    text default '',
  greeting_message  text default '',
  -- Presence
  last_seen_at timestamptz default now(),
  created_at   timestamptz not null default now(),
  updated_at   timestamptz not null default now()
);

-- ------------------------------------------------------------
-- chats — ek chat kamra: direct (1-1), group, ya channel
-- ------------------------------------------------------------
create table if not exists public.chats (
  id          uuid primary key default gen_random_uuid(),
  type        text not null check (type in ('direct','group','channel')),
  name        text default '',            -- group/channel ka naam
  avatar_url  text default '',
  created_by  uuid references public.profiles(id) on delete set null,
  created_at  timestamptz not null default now()
);

-- ------------------------------------------------------------
-- chat_members — kaun kis chat me hai (role: owner/admin/member/subscriber)
-- ------------------------------------------------------------
create table if not exists public.chat_members (
  chat_id   uuid not null references public.chats(id) on delete cascade,
  user_id   uuid not null references public.profiles(id) on delete cascade,
  role      text not null default 'member'
            check (role in ('owner','admin','member','subscriber')),
  joined_at timestamptz not null default now(),
  primary key (chat_id, user_id)
);

-- ------------------------------------------------------------
-- messages — har tarah ka message ek hi table me
--   type: text | image | document | voice | poll
--   document ki asli file Storage bucket "documents" me jayegi,
--   yahan sirf uski jaankari (doc_name, doc_size, doc_path) rahegi.
--   poll ka sawaal + options + votes "poll" (jsonb) me rahenge.
--   reactions bhi jsonb: [{ "emoji": "❤️", "by": "<user uuid>" }]
-- ------------------------------------------------------------
create table if not exists public.messages (
  id          uuid primary key default gen_random_uuid(),
  chat_id     uuid not null references public.chats(id) on delete cascade,
  sender_id   uuid not null references public.profiles(id) on delete cascade,
  type        text not null default 'text'
              check (type in ('text','image','document','voice','poll')),
  text        text default '',
  media_url   text default '',            -- image / voice file ka path (Storage)
  doc_name    text default '',
  doc_size    int  default 0,
  doc_path    text default '',            -- Storage "documents" bucket path
  poll        jsonb,                      -- {q, multi, options:[{t, votes:[uuid]}]}
  reply_to    uuid references public.messages(id) on delete set null,
  forwarded   boolean not null default false,
  reactions   jsonb not null default '[]'::jsonb,
  created_at  timestamptz not null default now()
);

-- ------------------------------------------------------------
-- statuses — 24 ghante me expire hone wali status
-- ------------------------------------------------------------
create table if not exists public.statuses (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references public.profiles(id) on delete cascade,
  type       text not null check (type in ('text','photo')),
  text       text default '',
  media_url  text default '',
  bg         int  default 0,
  created_at timestamptz not null default now(),
  expires_at timestamptz not null default (now() + interval '24 hours')
);

-- ------------------------------------------------------------
-- catalog_items — business account ki dukaan (catalog)
-- ------------------------------------------------------------
create table if not exists public.catalog_items (
  id         uuid primary key default gen_random_uuid(),
  owner_id   uuid not null references public.profiles(id) on delete cascade,
  emoji      text default '🛍️',
  name       text not null,
  price      numeric(10,2) not null default 0,
  description text default '',
  photo_url  text default '',
  created_at timestamptz not null default now()
);

-- ------------------------------------------------------------
-- quick_replies — business ke /shortcut wale taiyaar jawab
-- ------------------------------------------------------------
create table if not exists public.quick_replies (
  id        uuid primary key default gen_random_uuid(),
  owner_id  uuid not null references public.profiles(id) on delete cascade,
  shortcut  text not null,                -- jaise '/dhanyavaad'
  body      text not null,                -- poora sandesh
  unique (owner_id, shortcut)
);

-- ===================== INDEXES =====================
create index if not exists idx_members_user   on public.chat_members(user_id);
create index if not exists idx_messages_chat  on public.messages(chat_id, created_at);
create index if not exists idx_statuses_user  on public.statuses(user_id, expires_at);
create index if not exists idx_catalog_owner  on public.catalog_items(owner_id);

-- ============================================================
-- ROW LEVEL SECURITY (RLS) — STARTER SET
-- Niyam: user sirf UNHI chats ke messages padh/likh sakta hai
-- jinka woh member hai. Profile sab dekh sakte hain (contact
-- khojne ke liye), badal sirf apni sakta hai.
-- ============================================================
alter table public.profiles      enable row level security;
alter table public.chats         enable row level security;
alter table public.chat_members  enable row level security;
alter table public.messages      enable row level security;
alter table public.statuses      enable row level security;
alter table public.catalog_items enable row level security;
alter table public.quick_replies enable row level security;

-- Helper: kya current user is chat ka member hai?
create or replace function public.is_chat_member(p_chat uuid)
returns boolean language sql security definer stable as $$
  select exists(
    select 1 from public.chat_members
    where chat_id = p_chat and user_id = auth.uid()
  );
$$;

-- profiles: sab padh sakte hain, sirf apna badlein
create policy "profiles read all"   on public.profiles
  for select using (true);
create policy "profiles insert own" on public.profiles
  for insert with check (id = auth.uid());
create policy "profiles update own" on public.profiles
  for update using (id = auth.uid());

-- chats: member hi dekh sakta hai; koi bhi login user bana sakta hai
create policy "chats read member"   on public.chats
  for select using (public.is_chat_member(id));
create policy "chats insert auth"   on public.chats
  for insert with check (auth.uid() is not null);
create policy "chats update member" on public.chats
  for update using (public.is_chat_member(id));

-- chat_members: member apni chat ki member-list dekh sakta hai
create policy "members read member" on public.chat_members
  for select using (public.is_chat_member(chat_id));
create policy "members insert auth" on public.chat_members
  for insert with check (auth.uid() is not null);
create policy "members delete self" on public.chat_members
  for delete using (user_id = auth.uid());

-- messages: member padhe, member bheje (apne naam se hi)
create policy "messages read member"   on public.messages
  for select using (public.is_chat_member(chat_id));
create policy "messages insert member" on public.messages
  for insert with check (sender_id = auth.uid() and public.is_chat_member(chat_id));
create policy "messages update sender" on public.messages
  for update using (sender_id = auth.uid());  -- reactions ke liye baad me vistaar

-- statuses: login users dekh sakte hain (expire filter app karega),
-- sirf apni status daal/mita sakte hain
create policy "statuses read auth"    on public.statuses
  for select using (auth.uid() is not null);
create policy "statuses insert own"   on public.statuses
  for insert with check (user_id = auth.uid());
create policy "statuses delete own"   on public.statuses
  for delete using (user_id = auth.uid());

-- catalog: sab padh sakte hain, sirf owner badle
create policy "catalog read all"    on public.catalog_items
  for select using (true);
create policy "catalog write own"   on public.catalog_items
  for all using (owner_id = auth.uid()) with check (owner_id = auth.uid());

-- quick replies: sirf owner ka, sirf owner ke liye
create policy "quick replies own"   on public.quick_replies
  for all using (owner_id = auth.uid()) with check (owner_id = auth.uid());

-- ============================================================
-- REALTIME: messages par realtime on karna (app me turant message)
-- Supabase dashboard -> Database -> Replication -> "messages"
-- table ko supabase_realtime publication me jodein, YA ye chalayein:
-- ============================================================
-- alter publication supabase_realtime add table public.messages;
-- alter publication supabase_realtime add table public.statuses;

-- ============================================================
-- STORAGE BUCKETS (dashboard -> Storage -> New bucket):
--   avatars    (public)  — profile photos
--   media      (private) — chat photos + voice notes
--   documents  (private) — bheji gayi files/documents
-- Bucket policies (starter): login user upload kar sake,
-- sirf chat members media/documents padh sakein — ye policies
-- dashboard me banayein ya launch ke samay SQL se jodein.
-- ============================================================

-- ============================================================
-- v7 ADD-ON — Realtime + Storage (LetsTalk Live ke liye)
-- Ye hissa v7 app ke saath naya hai. Poori file ek saath RUN karo.
-- ============================================================

-- Realtime: naye messages turant dusre phone par (INSERT events)
do $$ begin
  alter publication supabase_realtime add table public.messages;
exception when duplicate_object then null; end $$;
do $$ begin
  alter publication supabase_realtime add table public.statuses;
exception when duplicate_object then null; end $$;

-- Storage buckets (dashboard me banane ki zaroorat nahi — yahin ban jaate hain)
insert into storage.buckets (id, name, public)
values ('avatars','avatars',true),
       ('media','media',false),
       ('documents','documents',false)
on conflict (id) do nothing;

-- Storage policies: login user upload kare, login user padhe
drop policy if exists "media upload auth" on storage.objects;
create policy "media upload auth" on storage.objects
  for insert to authenticated with check (bucket_id = 'media');
drop policy if exists "media read auth" on storage.objects;
create policy "media read auth" on storage.objects
  for select to authenticated using (bucket_id = 'media');
drop policy if exists "avatars upload auth" on storage.objects;
create policy "avatars upload auth" on storage.objects
  for insert to authenticated with check (bucket_id = 'avatars');
drop policy if exists "avatars read all" on storage.objects;
create policy "avatars read all" on storage.objects
  for select using (bucket_id = 'avatars');
drop policy if exists "documents upload auth" on storage.objects;
create policy "documents upload auth" on storage.objects
  for insert to authenticated with check (bucket_id = 'documents');
drop policy if exists "documents read auth" on storage.objects;
create policy "documents read auth" on storage.objects
  for select to authenticated using (bucket_id = 'documents');
