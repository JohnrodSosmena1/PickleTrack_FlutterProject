-- =============================================================================
-- PickleTrack - Supabase PostgreSQL Schema, RLS Policies & Realtime Setup
-- =============================================================================
-- Run this script in the Supabase SQL Editor (Dashboard > SQL Editor) on a
-- fresh project. If you already ran v1 of schema.sql, run supabase/upgrade_v2.sql.
-- =============================================================================

create extension if not exists "uuid-ossp";

-- -----------------------------------------------------------------------------
-- 1. USERS TABLE
-- -----------------------------------------------------------------------------
create table if not exists public.users (
  id text primary key,
  full_name text not null,
  email text not null unique,
  role text not null default 'player',
  profile_picture_url text,
  player_level text default 'notEvaluated',
  specialization text,
  bio text,
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

-- -----------------------------------------------------------------------------
-- 2. COACH PROFILES (Explore Hub)
-- -----------------------------------------------------------------------------
create table if not exists public.coach_profiles (
  user_id text primary key references public.users(id) on delete cascade,
  display_name text not null,
  photo_url text,
  city text not null default 'Manila',
  years_experience integer default 1,
  specialties text[] default '{}',
  skill_levels text[] default '{}',
  hourly_rate numeric default 0,
  bio text,
  available_schedule text,
  is_active boolean default true,
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

-- -----------------------------------------------------------------------------
-- 3. COURTS (Explore Hub)
-- -----------------------------------------------------------------------------
create table if not exists public.courts (
  id text primary key,
  name text not null,
  city text not null,
  address text not null,
  image_urls text[] default '{}',
  court_count integer default 1,
  opening_time text,
  closing_time text,
  facilities text[] default '{}',
  hourly_rate numeric default 0,
  coach_ids text[] default '{}',
  created_at timestamptz default now()
);

-- -----------------------------------------------------------------------------
-- 4. COACHING ROOMS
-- -----------------------------------------------------------------------------
create table if not exists public.coaching_rooms (
  id text primary key,
  coach_id text not null references public.users(id),
  coach_name text not null,
  coach_avatar_url text,
  player_id text not null references public.users(id),
  player_name text not null,
  player_avatar_url text,
  invitation_id text,
  program_name text not null,
  start_date timestamptz not null,
  planned_end_date timestamptz not null,
  completed_at timestamptz,
  status text not null default 'active',
  main_goal text not null default '',
  secondary_goals text[] default '{}',
  training_frequency text default '2x per week',
  total_sessions integer default 0,
  latest_evaluation_score numeric,
  completion_notes text,
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

-- -----------------------------------------------------------------------------
-- 5. INVITATIONS
-- -----------------------------------------------------------------------------
create table if not exists public.invitations (
  id text primary key,
  coach_id text not null references public.users(id),
  coach_name text not null,
  coach_avatar_url text,
  player_id text default '',
  player_name text not null,
  player_email text not null default '',
  proposed_program_name text not null,
  proposed_duration text not null,
  proposed_start_date timestamptz not null,
  message text,
  status text not null default 'pending',
  created_at timestamptz default now(),
  responded_at timestamptz
);

-- -----------------------------------------------------------------------------
-- 6. EVALUATIONS
-- -----------------------------------------------------------------------------
create table if not exists public.evaluations (
  id text primary key,
  room_id text not null references public.coaching_rooms(id) on delete cascade,
  coach_id text not null references public.users(id),
  player_id text not null references public.users(id),
  evaluation_type text not null default 'progress',
  evaluation_date timestamptz not null default now(),
  skill_ratings jsonb not null default '{}'::jsonb,
  observations jsonb not null default '{}'::jsonb,
  general_notes text,
  overall_score numeric not null default 0.0,
  assigned_level text not null default 'developing',
  created_at timestamptz default now()
);

-- -----------------------------------------------------------------------------
-- 7. DRILLS LIBRARY
-- -----------------------------------------------------------------------------
create table if not exists public.drills (
  id text primary key,
  name text not null,
  category text not null,
  difficulty text not null default 'intermediate',
  objective text not null,
  description text not null,
  instructions text[] default '{}',
  recommended_repetitions integer default 20,
  equipment text,
  image_url text,
  creator_id text,
  is_public boolean default true,
  created_at timestamptz default now()
);

-- -----------------------------------------------------------------------------
-- 8. TRAINING PROGRAMS
-- -----------------------------------------------------------------------------
create table if not exists public.training_programs (
  id text primary key,
  room_id text not null references public.coaching_rooms(id) on delete cascade,
  name text not null,
  description text,
  main_goal text not null default '',
  secondary_goals text[] default '{}',
  start_date timestamptz not null,
  end_date timestamptz not null,
  training_frequency text default '2x per week',
  status text not null default 'active',
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

-- -----------------------------------------------------------------------------
-- 9. DRILL ASSIGNMENTS
-- -----------------------------------------------------------------------------
create table if not exists public.drill_assignments (
  id text primary key,
  room_id text not null references public.coaching_rooms(id) on delete cascade,
  program_id text not null references public.training_programs(id) on delete cascade,
  drill_id text not null references public.drills(id),
  drill_name text not null,
  drill_category text not null,
  target_repetitions integer default 20,
  target_successful_attempts integer default 14,
  target_accuracy numeric default 70.0,
  week_number integer default 1,
  scheduled_date timestamptz,
  instructions text,
  coach_notes text,
  status text not null default 'assigned',
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

-- -----------------------------------------------------------------------------
-- 10. TRAINING SESSIONS
-- -----------------------------------------------------------------------------
create table if not exists public.training_sessions (
  id text primary key,
  room_id text not null references public.coaching_rooms(id) on delete cascade,
  coach_id text not null references public.users(id),
  player_id text not null references public.users(id),
  session_date timestamptz not null,
  start_time text default '5:00 PM',
  end_time text default '6:30 PM',
  attendance_status text default 'present',
  session_status text default 'completed',
  drills_covered text[] default '{}',
  notes text,
  feedback text,
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

-- -----------------------------------------------------------------------------
-- 11. DRILL RESULTS (Supports both coaching sessions and solo drill practice)
-- -----------------------------------------------------------------------------
create table if not exists public.drill_results (
  id text primary key,
  room_id text not null default 'solo',
  session_id text not null default 'solo',
  player_id text,
  drill_id text not null references public.drills(id),
  drill_name text not null,
  assignment_id text,
  attempts integer default 20,
  successful_attempts integer default 14,
  accuracy numeric default 70.0,
  notes text,
  recorded_by text,
  is_solo boolean default false,
  created_at timestamptz default now()
);

-- -----------------------------------------------------------------------------
-- 12. COACH FEEDBACK
-- -----------------------------------------------------------------------------
create table if not exists public.coach_feedback (
  id text primary key,
  room_id text not null references public.coaching_rooms(id) on delete cascade,
  session_id text,
  assignment_id text,
  coach_id text not null references public.users(id),
  coach_name text not null,
  player_id text not null references public.users(id),
  message text not null,
  created_at timestamptz default now()
);

-- -----------------------------------------------------------------------------
-- 13. ACTIVITY TIMELINE
-- -----------------------------------------------------------------------------
create table if not exists public.activity_items (
  id text primary key,
  actor_id text not null references public.users(id),
  actor_name text not null,
  actor_avatar_url text,
  room_id text,
  recipient_id text,
  type text not null,
  description text not null,
  created_at timestamptz default now()
);

-- -----------------------------------------------------------------------------
-- 14. HOSTED COACHING SESSION LISTINGS (Explore Hub)
-- -----------------------------------------------------------------------------
create table if not exists public.coaching_session_listings (
  id text primary key,
  coach_id text not null references public.users(id),
  coach_name text not null,
  coach_avatar_url text,
  court_id text,
  court_name text default '',
  venue text not null default '',
  city text not null default 'Manila',
  title text not null,
  date_time timestamptz not null default now(),
  date_string text default '',
  start_time text default '',
  end_time text default '',
  skill_level text not null default 'All Levels',
  total_slots integer default 8,
  slots_total integer default 8,
  booked_slots integer default 0,
  slots_taken integer default 0,
  price numeric default 0,
  description text default '',
  created_at timestamptz default now()
);

-- -----------------------------------------------------------------------------
-- 15. COACHING REQUESTS & BOOKINGS (Explore Hub <-> Rooms)
-- -----------------------------------------------------------------------------
create table if not exists public.coaching_requests (
  id text primary key,
  player_id text not null references public.users(id),
  player_name text not null,
  player_email text default '',
  player_avatar_url text,
  coach_id text not null references public.users(id),
  coach_name text not null,
  request_type text not null default 'coaching',
  target_id text,
  session_id text,
  target_title text not null,
  preferred_schedule text,
  skill_level text,
  message text,
  status text not null default 'pending',
  created_at timestamptz default now(),
  responded_at timestamptz,
  updated_at timestamptz default now()
);

-- -----------------------------------------------------------------------------
-- 16. MATCH SCORE RECORDS (Universal Feature for All Players & Coaches)
-- -----------------------------------------------------------------------------
create table if not exists public.matches (
  id text primary key,
  user_id text not null references public.users(id) on delete cascade,
  match_type text not null default 'Doubles',
  played_at timestamptz not null default now(),
  venue text not null default '',
  partner_name text,
  opponent_names text[] default '{}',
  my_score integer not null default 11,
  opponent_score integer not null default 0,
  games jsonb default '[]'::jsonb,
  won boolean not null default true,
  notes text default '',
  rating_delta numeric default 0,
  created_at timestamptz default now()
);

-- -----------------------------------------------------------------------------
-- 17. OPEN PLAY / PICKUP SESSIONS (Community Finder for All Users)
-- -----------------------------------------------------------------------------
create table if not exists public.open_play_sessions (
  id text primary key,
  host_id text not null references public.users(id) on delete cascade,
  host_name text not null,
  host_role text not null default 'player',
  title text not null,
  court_id text,
  court_name text not null,
  city text not null default 'Manila',
  date_time timestamptz not null,
  duration_minutes integer default 120,
  skill_bracket text not null default 'All Levels',
  max_players integer default 8,
  participant_ids text[] default '{}',
  participant_names text[] default '{}',
  fee_per_player numeric default 0,
  notes text default '',
  status text not null default 'open',
  created_at timestamptz default now()
);

-- -----------------------------------------------------------------------------
-- 18. COURT BOOKINGS (Court Reservations from Explore -> Schedule)
-- -----------------------------------------------------------------------------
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

-- -----------------------------------------------------------------------------
-- INDEXES FOR FAST FILTERING AND QUERYING
-- -----------------------------------------------------------------------------
create index if not exists idx_coaching_rooms_coach on public.coaching_rooms(coach_id);
create index if not exists idx_coaching_rooms_player on public.coaching_rooms(player_id);
create index if not exists idx_invitations_users on public.invitations(coach_id, player_id);
create index if not exists idx_invitations_email on public.invitations(player_email);
create index if not exists idx_evaluations_room on public.evaluations(room_id);
create index if not exists idx_training_sessions_room on public.training_sessions(room_id);
create index if not exists idx_drill_assignments_room on public.drill_assignments(room_id);
create index if not exists idx_drill_results_session on public.drill_results(session_id);
create index if not exists idx_drill_results_player on public.drill_results(player_id);
create index if not exists idx_coach_feedback_room on public.coach_feedback(room_id);
create index if not exists idx_activity_items_room on public.activity_items(room_id);
create index if not exists idx_activity_items_actor on public.activity_items(actor_id);
create index if not exists idx_coaching_requests_coach on public.coaching_requests(coach_id);
create index if not exists idx_coaching_requests_player on public.coaching_requests(player_id);
create index if not exists idx_session_listings_coach on public.coaching_session_listings(coach_id);
create index if not exists idx_courts_city on public.courts(city);
create index if not exists idx_coach_profiles_city on public.coach_profiles(city);
create index if not exists idx_matches_user on public.matches(user_id);
create index if not exists idx_open_play_city on public.open_play_sessions(city);
create index if not exists idx_court_bookings_user on public.court_bookings(user_id);
create index if not exists idx_court_bookings_start on public.court_bookings(start_date_time);

-- -----------------------------------------------------------------------------
-- ROW LEVEL SECURITY (RLS) POLICIES
-- -----------------------------------------------------------------------------
alter table public.users enable row level security;
alter table public.coach_profiles enable row level security;
alter table public.courts enable row level security;
alter table public.coaching_rooms enable row level security;
alter table public.invitations enable row level security;
alter table public.evaluations enable row level security;
alter table public.drills enable row level security;
alter table public.training_programs enable row level security;
alter table public.drill_assignments enable row level security;
alter table public.training_sessions enable row level security;
alter table public.drill_results enable row level security;
alter table public.coach_feedback enable row level security;
alter table public.activity_items enable row level security;
alter table public.coaching_session_listings enable row level security;
alter table public.coaching_requests enable row level security;
alter table public.matches enable row level security;
alter table public.open_play_sessions enable row level security;
alter table public.court_bookings enable row level security;

-- Public / Explore reads & directory writes
create policy "Allow public read of courts" on public.courts for select using (true);
create policy "Allow authenticated insert/update of courts" on public.courts for all using (auth.role() = 'authenticated') with check (auth.role() = 'authenticated');

create policy "Allow public read of active coach profiles" on public.coach_profiles for select using (true);
create policy "Coaches can manage own profile" on public.coach_profiles for all
  using (auth.uid()::text = user_id)
  with check (auth.uid()::text = user_id);

create policy "Allow public read of session listings" on public.coaching_session_listings for select using (true);
create policy "Coaches can manage own session listings" on public.coaching_session_listings for all
  using (auth.uid()::text = coach_id)
  with check (auth.uid()::text = coach_id);

create policy "Allow public read of public drills" on public.drills for select using (true);
create policy "Authenticated users can insert/update drills" on public.drills for all
  using (auth.role() = 'authenticated')
  with check (auth.role() = 'authenticated');

-- Users
create policy "Allow authenticated read of user profiles" on public.users for select using (auth.role() = 'authenticated');
create policy "Users can insert own profile" on public.users for insert with check (auth.uid()::text = id);
create policy "Users can update own profile" on public.users for update using (auth.uid()::text = id);

-- Coaching Rooms
create policy "Users can read own rooms" on public.coaching_rooms for select
  using (auth.uid()::text = coach_id or auth.uid()::text = player_id);
create policy "Participants can insert rooms" on public.coaching_rooms for insert
  with check (auth.uid()::text = coach_id or auth.uid()::text = player_id);
create policy "Coaches and players can update own rooms" on public.coaching_rooms for update
  using (auth.uid()::text = coach_id or auth.uid()::text = player_id);

-- Invitations
create policy "Participants can read invitations" on public.invitations for select
  using (
    auth.uid()::text = coach_id
    or auth.uid()::text = player_id
    or lower(coalesce(auth.jwt()->>'email', '')) = lower(player_email)
  );
create policy "Coaches can insert invitations" on public.invitations for insert
  with check (auth.uid()::text = coach_id);
create policy "Participants can update invitations" on public.invitations for update
  using (
    auth.uid()::text = coach_id
    or auth.uid()::text = player_id
    or lower(coalesce(auth.jwt()->>'email', '')) = lower(player_email)
  );

-- Evaluations
create policy "Participants can read evaluations" on public.evaluations for select
  using (auth.uid()::text = coach_id or auth.uid()::text = player_id);
create policy "Coaches can write evaluations" on public.evaluations for all
  using (auth.uid()::text = coach_id)
  with check (auth.uid()::text = coach_id);

-- Training Programs
create policy "Room participants can read training programs" on public.training_programs for select
  using (exists (
    select 1 from public.coaching_rooms r
    where r.id = room_id and (auth.uid()::text = r.coach_id or auth.uid()::text = r.player_id)
  ));
create policy "Room coaches can manage training programs" on public.training_programs for all
  using (exists (
    select 1 from public.coaching_rooms r
    where r.id = room_id and (auth.uid()::text = r.coach_id or auth.uid()::text = r.player_id)
  ))
  with check (exists (
    select 1 from public.coaching_rooms r
    where r.id = room_id and (auth.uid()::text = r.coach_id or auth.uid()::text = r.player_id)
  ));

-- Drill Assignments
create policy "Room participants can access drill assignments" on public.drill_assignments for all
  using (exists (
    select 1 from public.coaching_rooms r
    where r.id = room_id and (auth.uid()::text = r.coach_id or auth.uid()::text = r.player_id)
  ))
  with check (exists (
    select 1 from public.coaching_rooms r
    where r.id = room_id and (auth.uid()::text = r.coach_id or auth.uid()::text = r.player_id)
  ));

-- Training Sessions
create policy "Participants can access training sessions" on public.training_sessions for all
  using (auth.uid()::text = coach_id or auth.uid()::text = player_id)
  with check (auth.uid()::text = coach_id or auth.uid()::text = player_id);

-- Drill Results (Supports solo drills and room session drills)
create policy "Users can access own or room drill results" on public.drill_results for all
  using (
    auth.uid()::text = player_id
    or auth.uid()::text = recorded_by
    or exists (
      select 1 from public.coaching_rooms r
      where r.id = room_id and (auth.uid()::text = r.coach_id or auth.uid()::text = r.player_id)
    )
  )
  with check (
    auth.uid()::text = player_id
    or auth.uid()::text = recorded_by
    or exists (
      select 1 from public.coaching_rooms r
      where r.id = room_id and (auth.uid()::text = r.coach_id or auth.uid()::text = r.player_id)
    )
  );

-- Coach Feedback
create policy "Participants can read coach feedback" on public.coach_feedback for select
  using (auth.uid()::text = coach_id or auth.uid()::text = player_id);
create policy "Coaches can manage feedback" on public.coach_feedback for all
  using (auth.uid()::text = coach_id)
  with check (auth.uid()::text = coach_id);

-- Activity Items
create policy "Participants can read activity items" on public.activity_items for select
  using (
    auth.uid()::text = actor_id
    or auth.uid()::text = coalesce(recipient_id, '')
    or exists (
      select 1 from public.coaching_rooms r
      where r.id = room_id and (auth.uid()::text = r.coach_id or auth.uid()::text = r.player_id)
    )
  );
create policy "Authenticated users can insert activity items" on public.activity_items for insert
  with check (auth.uid()::text = actor_id);

-- Coaching Requests & Bookings
create policy "Participants can read coaching requests" on public.coaching_requests for select
  using (auth.uid()::text = player_id or auth.uid()::text = coach_id);
create policy "Players can create coaching requests" on public.coaching_requests for insert
  with check (auth.uid()::text = player_id);
create policy "Participants can update coaching requests" on public.coaching_requests for update
  using (auth.uid()::text = coach_id or auth.uid()::text = player_id);

-- Match Score Records (Universal)
create policy "Users can manage own match records" on public.matches for all
  using (auth.uid()::text = user_id)
  with check (auth.uid()::text = user_id);

-- Open Play Pickup Sessions (Community)
create policy "Authenticated users can read open play sessions" on public.open_play_sessions for select
  using (true);
create policy "Hosts can insert open play sessions" on public.open_play_sessions for insert
  with check (auth.uid()::text = host_id);
create policy "Authenticated users can RSVP/update open play" on public.open_play_sessions for update
  using (auth.role() = 'authenticated');
create policy "Hosts can delete own open play sessions" on public.open_play_sessions for delete
  using (auth.uid()::text = host_id);

-- Court Bookings (Explore -> Schedule)
create policy "Users can manage own court bookings" on public.court_bookings for all
  using (auth.uid()::text = user_id)
  with check (auth.uid()::text = user_id);

-- -----------------------------------------------------------------------------
-- REALTIME SUBSCRIPTION ENABLING
-- -----------------------------------------------------------------------------
alter publication supabase_realtime add table public.coaching_rooms;
alter publication supabase_realtime add table public.invitations;
alter publication supabase_realtime add table public.coaching_requests;
alter publication supabase_realtime add table public.coaching_session_listings;
alter publication supabase_realtime add table public.activity_items;
alter publication supabase_realtime add table public.coach_feedback;
alter publication supabase_realtime add table public.open_play_sessions;
alter publication supabase_realtime add table public.matches;
alter publication supabase_realtime add table public.court_bookings;
