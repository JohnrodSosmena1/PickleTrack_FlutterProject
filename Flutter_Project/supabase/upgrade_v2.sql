-- =============================================================================
-- PickleTrack - Idempotent Database Upgrade Script (v1 -> v2)
-- =============================================================================
-- Run this in your Supabase SQL Editor (Dashboard > SQL Editor > New query)
-- if you already executed the original supabase/schema.sql.
-- Safe to re-run multiple times cleanly.
-- =============================================================================

-- 1. Align existing table columns & relax incompatible NOT NULL / FK constraints
alter table public.courts add column if not exists coach_ids text[] default '{}';

alter table public.invitations add column if not exists player_email text not null default '';
alter table public.invitations drop constraint if exists invitations_player_id_fkey;
alter table public.invitations alter column player_id set default '';
alter table public.invitations alter column player_id drop not null;

alter table public.drill_results drop constraint if exists drill_results_room_id_fkey;
alter table public.drill_results drop constraint if exists drill_results_session_id_fkey;
alter table public.drill_results alter column room_id set default 'solo';
alter table public.drill_results alter column session_id set default 'solo';
alter table public.drill_results add column if not exists player_id text;
alter table public.drill_results add column if not exists is_solo boolean default false;

alter table public.coach_feedback add column if not exists session_id text;
alter table public.coach_feedback add column if not exists assignment_id text;

alter table public.activity_items add column if not exists recipient_id text;

alter table public.coaching_session_listings drop constraint if exists coaching_session_listings_court_id_fkey;
alter table public.coaching_session_listings alter column court_id drop not null;
alter table public.coaching_session_listings alter column court_name set default '';
alter table public.coaching_session_listings alter column court_name drop not null;
alter table public.coaching_session_listings alter column date_string set default '';
alter table public.coaching_session_listings alter column date_string drop not null;
alter table public.coaching_session_listings alter column start_time set default '';
alter table public.coaching_session_listings alter column start_time drop not null;
alter table public.coaching_session_listings alter column end_time set default '';
alter table public.coaching_session_listings alter column end_time drop not null;
alter table public.coaching_session_listings add column if not exists venue text not null default '';
alter table public.coaching_session_listings add column if not exists date_time timestamptz not null default now();
alter table public.coaching_session_listings add column if not exists total_slots integer default 8;
alter table public.coaching_session_listings add column if not exists booked_slots integer default 0;
alter table public.coaching_session_listings add column if not exists description text default '';

alter table public.coaching_requests drop constraint if exists coaching_requests_session_id_fkey;
alter table public.coaching_requests add column if not exists player_email text default '';
alter table public.coaching_requests add column if not exists target_id text;
alter table public.coaching_requests add column if not exists responded_at timestamptz;

-- 2. New Universal Feature Tables: Match Score Tracker & Open Play Finder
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

-- 3. New Indexes
create index if not exists idx_invitations_email on public.invitations(player_email);
create index if not exists idx_drill_results_player on public.drill_results(player_id);
create index if not exists idx_activity_items_room on public.activity_items(room_id);
create index if not exists idx_activity_items_actor on public.activity_items(actor_id);
create index if not exists idx_matches_user on public.matches(user_id);
create index if not exists idx_open_play_city on public.open_play_sessions(city);

-- 4. Enable RLS everywhere
alter table public.matches enable row level security;
alter table public.open_play_sessions enable row level security;

-- 5. Recreate Complete RLS Policies safely
drop policy if exists "Allow authenticated insert/update of courts" on public.courts;
create policy "Allow authenticated insert/update of courts" on public.courts for all
  using (auth.role() = 'authenticated')
  with check (auth.role() = 'authenticated');

drop policy if exists "Coaches can manage own profile" on public.coach_profiles;
create policy "Coaches can manage own profile" on public.coach_profiles for all
  using (auth.uid()::text = user_id)
  with check (auth.uid()::text = user_id);

drop policy if exists "Coaches can manage own session listings" on public.coaching_session_listings;
create policy "Coaches can manage own session listings" on public.coaching_session_listings for all
  using (auth.uid()::text = coach_id)
  with check (auth.uid()::text = coach_id);

drop policy if exists "Authenticated users can insert/update drills" on public.drills;
create policy "Authenticated users can insert/update drills" on public.drills for all
  using (auth.role() = 'authenticated')
  with check (auth.role() = 'authenticated');

drop policy if exists "Coaches can insert rooms" on public.coaching_rooms;
drop policy if exists "Participants can insert rooms" on public.coaching_rooms;
create policy "Participants can insert rooms" on public.coaching_rooms for insert
  with check (auth.uid()::text = coach_id or auth.uid()::text = player_id);

drop policy if exists "Participants can read invitations" on public.invitations;
create policy "Participants can read invitations" on public.invitations for select
  using (
    auth.uid()::text = coach_id
    or auth.uid()::text = player_id
    or lower(coalesce(auth.jwt()->>'email', '')) = lower(player_email)
  );
drop policy if exists "Coaches can insert invitations" on public.invitations;
create policy "Coaches can insert invitations" on public.invitations for insert
  with check (auth.uid()::text = coach_id);
drop policy if exists "Participants can update invitations" on public.invitations;
create policy "Participants can update invitations" on public.invitations for update
  using (
    auth.uid()::text = coach_id
    or auth.uid()::text = player_id
    or lower(coalesce(auth.jwt()->>'email', '')) = lower(player_email)
  );

drop policy if exists "Participants can read evaluations" on public.evaluations;
create policy "Participants can read evaluations" on public.evaluations for select
  using (auth.uid()::text = coach_id or auth.uid()::text = player_id);
drop policy if exists "Coaches can write evaluations" on public.evaluations;
create policy "Coaches can write evaluations" on public.evaluations for all
  using (auth.uid()::text = coach_id)
  with check (auth.uid()::text = coach_id);

drop policy if exists "Room participants can read training programs" on public.training_programs;
create policy "Room participants can read training programs" on public.training_programs for select
  using (exists (
    select 1 from public.coaching_rooms r
    where r.id = room_id and (auth.uid()::text = r.coach_id or auth.uid()::text = r.player_id)
  ));
drop policy if exists "Room coaches can manage training programs" on public.training_programs;
create policy "Room coaches can manage training programs" on public.training_programs for all
  using (exists (
    select 1 from public.coaching_rooms r
    where r.id = room_id and (auth.uid()::text = r.coach_id or auth.uid()::text = r.player_id)
  ))
  with check (exists (
    select 1 from public.coaching_rooms r
    where r.id = room_id and (auth.uid()::text = r.coach_id or auth.uid()::text = r.player_id)
  ));

drop policy if exists "Room participants can access drill assignments" on public.drill_assignments;
create policy "Room participants can access drill assignments" on public.drill_assignments for all
  using (exists (
    select 1 from public.coaching_rooms r
    where r.id = room_id and (auth.uid()::text = r.coach_id or auth.uid()::text = r.player_id)
  ))
  with check (exists (
    select 1 from public.coaching_rooms r
    where r.id = room_id and (auth.uid()::text = r.coach_id or auth.uid()::text = r.player_id)
  ));

drop policy if exists "Participants can access training sessions" on public.training_sessions;
create policy "Participants can access training sessions" on public.training_sessions for all
  using (auth.uid()::text = coach_id or auth.uid()::text = player_id)
  with check (auth.uid()::text = coach_id or auth.uid()::text = player_id);

drop policy if exists "Users can access own or room drill results" on public.drill_results;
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

drop policy if exists "Participants can read coach feedback" on public.coach_feedback;
create policy "Participants can read coach feedback" on public.coach_feedback for select
  using (auth.uid()::text = coach_id or auth.uid()::text = player_id);
drop policy if exists "Coaches can manage feedback" on public.coach_feedback;
create policy "Coaches can manage feedback" on public.coach_feedback for all
  using (auth.uid()::text = coach_id)
  with check (auth.uid()::text = coach_id);

drop policy if exists "Participants can read activity items" on public.activity_items;
create policy "Participants can read activity items" on public.activity_items for select
  using (
    auth.uid()::text = actor_id
    or auth.uid()::text = coalesce(recipient_id, '')
    or exists (
      select 1 from public.coaching_rooms r
      where r.id = room_id and (auth.uid()::text = r.coach_id or auth.uid()::text = r.player_id)
    )
  );
drop policy if exists "Authenticated users can insert activity items" on public.activity_items;
create policy "Authenticated users can insert activity items" on public.activity_items for insert
  with check (auth.uid()::text = actor_id);

drop policy if exists "Users can manage own match records" on public.matches;
create policy "Users can manage own match records" on public.matches for all
  using (auth.uid()::text = user_id)
  with check (auth.uid()::text = user_id);

drop policy if exists "Authenticated users can read open play sessions" on public.open_play_sessions;
create policy "Authenticated users can read open play sessions" on public.open_play_sessions for select
  using (true);
drop policy if exists "Hosts can insert open play sessions" on public.open_play_sessions;
create policy "Hosts can insert open play sessions" on public.open_play_sessions for insert
  with check (auth.uid()::text = host_id);
drop policy if exists "Authenticated users can RSVP/update open play" on public.open_play_sessions;
create policy "Authenticated users can RSVP/update open play" on public.open_play_sessions for update
  using (auth.role() = 'authenticated');
drop policy if exists "Hosts can delete own open play sessions" on public.open_play_sessions;
create policy "Hosts can delete own open play sessions" on public.open_play_sessions for delete
  using (auth.uid()::text = host_id);

-- 6. Safe Realtime publication additions
do $$
begin
  alter publication supabase_realtime add table public.open_play_sessions;
exception when duplicate_object then null;
end $$;

do $$
begin
  alter publication supabase_realtime add table public.matches;
exception when duplicate_object then null;
end $$;

-- 7. Court Bookings (Explore -> Schedule sync)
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

do $$
begin
  alter publication supabase_realtime add table public.court_bookings;
exception when duplicate_object then null;
end $$;

-- 8. Replace reused female-presenting stock avatar on Juan Dela Cruz & Coach Mark with clean monogram placeholder (null)
update public.users
set profile_picture_url = null
where id in ('user_juan', 'coach_mark')
   or profile_picture_url like '%photo-1534528741775-53994a69daeb%';

update public.coach_profiles
set avatar_url = null
where user_id = 'coach_mark'
   or avatar_url like '%photo-1534528741775-53994a69daeb%';

update public.coaching_session_listings
set coach_avatar_url = null
where coach_id = 'coach_mark'
   or coach_avatar_url like '%photo-1534528741775-53994a69daeb%';

update public.coaching_rooms
set coach_avatar_url = null
where coach_id = 'coach_mark'
   or coach_avatar_url like '%photo-1534528741775-53994a69daeb%';

update public.coaching_rooms
set player_avatar_url = null
where player_id = 'user_juan'
   or player_avatar_url like '%photo-1534528741775-53994a69daeb%';
