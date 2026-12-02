-- =============================================================================
-- PickleTrack - Supabase Migration Script (v2 -> v3)
-- =============================================================================
-- Safe, idempotent migration script to bring any existing Supabase database
-- up to date with:
--   * Room Messenger Chat (room_messages)
--   * Court Coaching Applications (court_applications)
--   * Session-linked Evaluations (session_id, feedback, key_takeaways)
--   * Training Session Locations (location)
--   * Drill Result Status Badges (status: passed | needsImprovement | failed)
--   * Court Surface/Hiring metadata columns
--   * Realtime publication across all collaborative tables
--
-- Run this in Supabase Dashboard -> SQL Editor.
-- =============================================================================

-- 1. Missing columns on existing tables
alter table public.courts
  add column if not exists surface_type text default 'Cushioned Acrylic',
  add column if not exists net_type text default 'Permanent In-Ground',
  add column if not exists is_hiring_coaches boolean default true,
  add column if not exists coach_openings integer default 2,
  add column if not exists hiring_role text default 'Clinic & Private Lesson Coach',
  add column if not exists coach_compensation text default '₱600–₱900 / hr + Free Court Privileges',
  add column if not exists hiring_requirements text default 'PPR/IPTPA Certified, min 2 yrs experience';

alter table public.evaluations
  add column if not exists session_id text,
  add column if not exists feedback text,
  add column if not exists key_takeaways text[] default '{}';

alter table public.training_sessions
  add column if not exists location text default 'Davao Courts';

alter table public.drill_results
  add column if not exists status text default 'passed';

-- 2. Room Chat Messages (Messenger-style 2-way coaching room chat)
create table if not exists public.room_messages (
  id text primary key,
  room_id text not null references public.coaching_rooms(id) on delete cascade,
  sender_id text not null references public.users(id),
  sender_name text not null,
  sender_role text not null default 'player',
  sender_avatar_url text,
  text text not null,
  created_at timestamptz default now()
);

create index if not exists idx_room_messages_room_created
  on public.room_messages(room_id, created_at);

alter table public.room_messages enable row level security;

drop policy if exists "Room participants can read messages" on public.room_messages;
create policy "Room participants can read messages" on public.room_messages for select
  using (exists (
    select 1 from public.coaching_rooms r
    where r.id = room_id and (auth.uid()::text = r.coach_id or auth.uid()::text = r.player_id)
  ));

drop policy if exists "Room participants can send messages" on public.room_messages;
create policy "Room participants can send messages" on public.room_messages for insert
  with check (
    auth.uid()::text = sender_id
    and exists (
      select 1 from public.coaching_rooms r
      where r.id = room_id and (auth.uid()::text = r.coach_id or auth.uid()::text = r.player_id)
    )
  );

-- 3. Court Bookings (idempotent check in case v2 was skipped)
create table if not exists public.court_bookings (
  id text primary key,
  user_id text not null references public.users(id) on delete cascade,
  user_name text not null default '',
  court_id text not null,
  court_name text not null,
  city text not null default 'Manila',
  start_date_time timestamptz not null,
  end_date_time timestamptz not null,
  duration_minutes integer default 60,
  total_fee numeric default 0,
  status text not null default 'confirmed',
  notes text default '',
  created_at timestamptz default now()
);

create index if not exists idx_court_bookings_user on public.court_bookings(user_id);
create index if not exists idx_court_bookings_start on public.court_bookings(start_date_time);

alter table public.court_bookings enable row level security;

drop policy if exists "Users can manage own court bookings" on public.court_bookings;
create policy "Users can manage own court bookings" on public.court_bookings for all
  using (auth.uid()::text = user_id)
  with check (auth.uid()::text = user_id);

-- 4. Court Coaching Applications (Coaches applying to courts hiring staff)
create table if not exists public.court_applications (
  id text primary key,
  court_id text not null,
  court_name text not null,
  coach_id text not null references public.users(id) on delete cascade,
  coach_name text not null,
  status text not null default 'pending',
  pitch text not null default '',
  applied_at timestamptz default now()
);

create index if not exists idx_court_applications_coach on public.court_applications(coach_id);
create index if not exists idx_court_applications_court on public.court_applications(court_id);

alter table public.court_applications enable row level security;

drop policy if exists "Coaches can manage own court applications" on public.court_applications;
create policy "Coaches can manage own court applications" on public.court_applications for all
  using (auth.uid()::text = coach_id)
  with check (auth.uid()::text = coach_id);

-- 5. Safe Realtime Publication Additions Across All Collaborative Tables
do $$
begin
  alter publication supabase_realtime add table public.room_messages;
exception when duplicate_object then null;
end $$;

do $$
begin
  alter publication supabase_realtime add table public.evaluations;
exception when duplicate_object then null;
end $$;

do $$
begin
  alter publication supabase_realtime add table public.training_programs;
exception when duplicate_object then null;
end $$;

do $$
begin
  alter publication supabase_realtime add table public.drill_assignments;
exception when duplicate_object then null;
end $$;

do $$
begin
  alter publication supabase_realtime add table public.training_sessions;
exception when duplicate_object then null;
end $$;

do $$
begin
  alter publication supabase_realtime add table public.drill_results;
exception when duplicate_object then null;
end $$;

do $$
begin
  alter publication supabase_realtime add table public.coach_feedback;
exception when duplicate_object then null;
end $$;

do $$
begin
  alter publication supabase_realtime add table public.court_bookings;
exception when duplicate_object then null;
end $$;

do $$
begin
  alter publication supabase_realtime add table public.court_applications;
exception when duplicate_object then null;
end $$;

do $$
begin
  alter publication supabase_realtime add table public.coaching_rooms;
exception when duplicate_object then null;
end $$;

do $$
begin
  alter publication supabase_realtime add table public.coaching_requests;
exception when duplicate_object then null;
end $$;

do $$
begin
  alter publication supabase_realtime add table public.open_play_sessions;
exception when duplicate_object then null;
end $$;
