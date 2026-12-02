-- =============================================================================
-- PickleTrack - Sample Initial Data Seeding Script
-- =============================================================================
-- Run this in Supabase SQL Editor AFTER running schema.sql / upgrade_v2.sql.
-- Idempotent (on conflict do nothing) so it can be safely re-run.
-- =============================================================================

-- 1. SEED PUBLIC & DEMO USERS
insert into public.users (id, full_name, email, role, player_level, specialization, bio)
values
  ('user_juan', 'Juan Dela Cruz', 'juan@email.com', 'player', 'intermediate', null, 'Passionate pickleball player aiming for 3.5+ competitive readiness.'),
  ('coach_mark', 'Coach Mark', 'coach@pickletrack.com', 'coach', 'advanced', 'Kitchen Strategy & Tournament Prep', 'IPTPA Level 2 Certified Coach with 6+ years coaching competitive players in Metro Manila.'),
  ('coach_sarah', 'Coach Sarah', 'sarah@coach.com', 'coach', 'advanced', 'Junior & Beginner Development', 'PPR Certified Professional Coach specializing in fundamental biomechanics.'),
  ('coach_rico', 'Coach Rico', 'rico@coach.com', 'coach', 'advanced', 'Kitchen Strategy & Fast Hands', 'Former national badminton athlete turned pro pickleball competitor.'),
  ('coach_alex_smith', 'Coach Alex', 'alex.coach@pickletrack.com', 'coach', 'advanced', 'Serve & Return Foundations', 'Foundational footwork and consistency coach.')
on conflict (id) do nothing;

-- 2. SEED COACH PROFILES (EXPLORE HUB)
insert into public.coach_profiles (user_id, display_name, photo_url, city, years_experience, specialties, skill_levels, hourly_rate, bio, available_schedule, is_active)
values
  ('coach_mark', 'Coach Mark', null, 'Manila', 6, array['Third-Shot Drops', 'Match Strategy', 'Tournament Prep'], array['Intermediate', 'Advanced'], 800.0, 'IPTPA Level 2 certified coach dedicated to tactical kitchen mastery and winning competitive doubles strategy.', 'Mon-Sat 7:00 AM - 6:00 PM', true),
  ('coach_sarah', 'Coach Sarah', 'https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?w=400&auto=format&fit=crop&q=80', 'Davao', 4, array['Dinking Fundamentals', 'Body Positioning', 'Beginner Clinics'], array['Beginner', 'Intermediate'], 650.0, 'PPR Certified coach focused on smooth stroke biomechanics, quick footwork, and confidence building for all ages.', 'Tue-Sun 8:00 AM - 5:00 PM', true),
  ('coach_rico', 'Coach Rico', 'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=400&auto=format&fit=crop&q=80', 'Cebu', 5, array['Speedups & Counters', 'Erne & ATP Tactics', 'Mental Toughness'], array['Intermediate', 'Advanced'], 750.0, 'High-intensity tactical training focusing on fast kitchen exchanges, rapid resets, and aggressive finishing.', 'Mon-Fri 4:00 PM - 9:00 PM', true)
on conflict (user_id) do nothing;

-- 3. SEED COURTS (EXPLORE HUB)
insert into public.courts (id, name, city, address, image_urls, court_count, opening_time, closing_time, facilities, hourly_rate, coach_ids)
values
  ('court_bgc', 'Pickle Hub BGC', 'Manila', '9th Ave cor 30th St, Bonifacio Global City, Taguig', array['https://images.unsplash.com/photo-1554068865-24cecd4e34b8?w=800&auto=format&fit=crop&q=80'], 6, '6:00 AM', '10:00 PM', array['Covered Courts', 'LED Floodlights', 'Pro Shop', 'Showers', 'Equipment Rental'], 500.0, array['coach_mark']),
  ('court_davao', 'Davao Smash & Paddle', 'Davao', 'Quimpo Blvd, Ecoland, Matina, Davao City', array['https://images.unsplash.com/photo-1595435934249-5df7ed86e1c0?w=800&auto=format&fit=crop&q=80'], 4, '7:00 AM', '9:00 PM', array['Outdoor', 'Covered', 'Showers', 'Parking'], 300.0, array['coach_sarah']),
  ('court_cebu', 'Cebu Racquet & Paddle Club', 'Cebu', 'A.S. Fortuna St, Banilad, Mandaue City, Cebu', array['https://images.unsplash.com/photo-1622279457486-62dcc4a431d6?w=800&auto=format&fit=crop&q=80'], 5, '6:00 AM', '11:00 PM', array['Indoor', 'Aircon Lounge', 'Pro Shop', 'Showers'], 450.0, array['coach_rico'])
on conflict (id) do nothing;

-- 4. SEED DRILLS LIBRARY (MATCHES DemoDataSeeder drill_1..drill_10)
insert into public.drills (id, name, category, difficulty, objective, description, instructions, recommended_repetitions, equipment)
values
  ('drill_1', 'Cross-Court Dinking', 'Dinking', 'beginner', 'Build muscle memory, patience, and unattackable low trajectory in cross-court kitchen exchanges.', 'Both players stand diagonally at the non-volley zone (NVZ) kitchen line and engage in sustained cross-court dinking rallies.', array['Position feet shoulder-width apart behind kitchen line with paddle out in front.', 'Lift ball with shoulder push without wrist flicking.', 'Keep ball height within 2-4 inches above the net cord.', 'Aim cross-court into the opponent kitchen zone.', 'Perform 20 continuous controlled exchanges.'], 20, 'Paddle, 2 balls, court kitchen zone'),
  ('drill_2', 'Deep Serve Placement', 'Serving', 'intermediate', 'Develop high-percentage deep serves landing in the back 2 feet of the service box to pin opponents back.', 'Practice serving to corners and deep baseline targets under coach observation and target scoring.', array['Establish pre-serve routine and target point.', 'Maintain upward paddle arc with consistent contact below the waist.', 'Target the deep centerline and outer sideline corners.', 'Track target depth and landing accuracy across 20 serves.'], 20, 'Paddle, 10 pickleballs, baseline target cones'),
  ('drill_3', 'Third-Shot Drop Consistency', 'Third-Shot Drop', 'intermediate', 'Master the high-percentage soft arc drop from the baseline into the opposing kitchen to neutralize opponent advantage.', 'Player feeds or receives returns from baseline, dropping gently into the kitchen target hoops.', array['Stay balanced behind baseline with open paddle face.', 'Lift ball softly using legs and shoulder stroke.', 'Aim ball to apex on player side of the net and drop into the kitchen.', 'Move forward toward the NVZ after executing high quality drops.'], 20, 'Paddle, 12 balls, target hoops in kitchen'),
  ('drill_4', 'Third-Shot Drive Accuracy', 'Third-Shot Drive', 'intermediate', 'Apply topspin drive pressure on the third shot to force weak pop-ups from charging returners.', 'Hit controlled low topspin third-shot drives aimed at opponents'' hips and mid-court gaps.', array['Keep compact backswing and accelerate low-to-high through contact.', 'Aim 4-6 inches over the net cord toward opponent backhand hip.', 'Follow drive two steps forward ready to put away popup.', 'Record drives clearing net and landing in-bounds deep.'], 20, 'Paddle, 12 pickleballs, court net'),
  ('drill_5', 'Volley Reaction Drill', 'Volley', 'advanced', 'Increase hand speed, punch control, and block mechanics during rapid NVZ firefights.', 'Coach or wall feeds fast alternating balls at NVZ while player executes punch and block volleys.', array['Keep paddle at eye level in ready position between shots.', 'Punch with short 3-inch forward extension, avoiding backswing.', 'Angle paddle face down on attack volleys and soft on block resets.', 'Maintain athletic low stance and soft grip.'], 25, 'Paddle, bucket of balls or rebound wall'),
  ('drill_6', 'Groundstroke Consistency', 'Groundstrokes', 'beginner', 'Establish steady forehand and backhand baseline rallies with minimal unforced errors.', 'Cross-court groundstroke rally drill emphasizing knee bend, balanced weight transfer, and net clearance.', array['Keep eyes steady through paddle contact zone.', 'Brush upward slightly for natural safety arc over the net.', 'Recover to split-step position immediately after each swing.', 'Count balls clearing net into deep third without error.'], 25, 'Paddle, 6 pickleballs'),
  ('drill_7', 'Reset Under Pressure', 'Reset', 'advanced', 'Absorb hard drives from the mid-court transition zone and neutralize them safely into the NVZ.', 'Defender starts halfway to NVZ while feeder hits controlled pace toward feet; focus on soft absorption.', array['Relax grip pressure to 3/10 at impact.', 'Keep paddle out in front of knees with slight open angle.', 'Absorb pace smoothly instead of swinging back.', 'Drop ball softly into front kitchen zone.'], 20, 'Paddle, 15 pickleballs'),
  ('drill_8', 'Return of Serve Depth', 'Return of Serve', 'beginner', 'Pin serving team deep by returning consistently into the back four feet with time to reach the kitchen.', 'Return simulated serves deep to baseline corners and immediately transition toward the NVZ.', array['Prepare early during opponent serve motion.', 'Send deep high-margin arc toward backhand corner.', 'Sprint forward right after follow-through and split-step at NVZ.', 'Measure depth accuracy beyond transition line.'], 20, 'Paddle, 10 pickleballs, cones'),
  ('drill_9', 'Transition Zone Control', 'Transition', 'intermediate', 'Eliminate rushing mistakes while moving smoothly from baseline through no-mans land to NVZ.', 'Stop-and-split footwork drill where player advances two steps at a time and plays balanced mid-court balls.', array['Never hit on the run — plant wide in split-step on opponent contact.', 'Reset low balls softly rather than over-hitting from shins.', 'Step forward only when your shot stays below net height.'], 20, 'Paddle, 12 pickleballs'),
  ('drill_10', 'Doubles Positioning Drill', 'Strategy', 'intermediate', 'Synchronize partner spacing across the court to eliminate middle gaps and cover sidelines.', 'Two-player shadow and live movement drill shifting left and right together on a string.', array['Follow the ball laterally together keeping 8-10 ft partner gap.', 'Player closest to sideline takes the line; partner pinches middle.', 'Call every middle ball early with "Mine!" or "Yours!".'], 15, '2 paddles, 6 pickleballs')
on conflict (id) do nothing;

-- 5. SEED HOSTED COACHING SESSIONS (EXPLORE HUB)
insert into public.coaching_session_listings (
  id, title, coach_id, coach_name, coach_avatar_url, court_id, court_name, venue, city,
  date_time, date_string, start_time, end_time, skill_level, total_slots, slots_total, booked_slots, slots_taken, price, description
)
values
  (
    'sess_list_1', 'Kitchen Control & Dinking Masterclass', 'coach_mark', 'Coach Mark',
    null,
    'court_bgc', 'Pickle Hub BGC', 'Pickle Hub BGC', 'Manila',
    now() + interval '1 day 4 hours', 'Tomorrow', '4:00 PM', '5:30 PM',
    'Intermediate', 8, 8, 5, 5, 500.0,
    'Master unattackable soft dinks, cross-court placement, and patience in high-pressure kitchen rallies with live feedback.'
  ),
  (
    'sess_list_2', 'Intro to Pickleball: Fundamentals & Rules', 'coach_sarah', 'Coach Sarah',
    'https://images.unsplash.com/photo-1573496359142-b8d87734a5a2?w=400&auto=format&fit=crop&q=80',
    'court_davao', 'Davao Smash & Paddle', 'Davao Smash & Paddle', 'Davao',
    now() + interval '3 days 2 hours', 'In 3 Days', '9:00 AM', '10:30 AM',
    'Beginner', 6, 6, 2, 2, 350.0,
    'Comprehensive breakdown of continental paddle grip, legal underhand serves, non-volley zone rules, and side-out scoring.'
  ),
  (
    'sess_list_3', 'Advanced 3rd Shot Drops & Transitions', 'coach_rico', 'Coach Rico',
    'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=400&auto=format&fit=crop&q=80',
    'court_cebu', 'Cebu Racquet & Paddle Club', 'Cebu Racquet & Paddle Club', 'Cebu',
    now() + interval '4 days 6 hours', 'In 4 Days', '6:00 PM', '7:30 PM',
    'Advanced', 8, 8, 7, 7, 600.0,
    'Dial in apex trajectory, footwork stability, and midcourt neutralizers against aggressive deep drive returns.'
  )
on conflict (id) do nothing;

-- 6. SEED COMMUNITY OPEN PLAY PICKUP SESSIONS
insert into public.open_play_sessions (
  id, host_id, host_name, host_role, title, court_id, court_name, city, date_time, duration_minutes,
  skill_bracket, max_players, participant_ids, participant_names, fee_per_player, notes, status
)
values
  (
    'open_1', 'user_juan', 'Juan Dela Cruz', 'player',
    'BGC Evening Rotational Doubles (3.0–3.5)', 'court_bgc', 'Pickle Hub BGC', 'Manila',
    now() + interval '1 day 6 hours', 120, '3.0–3.5 Intermediate', 8,
    array['user_juan'], array['Juan Dela Cruz'], 250.0,
    'Paddle stacking format! Friendly competitive rallies to 11 win-by-2.', 'open'
  ),
  (
    'open_2', 'coach_mark', 'Coach Mark', 'coach',
    'Weekend All-Levels King of the Court', 'court_bgc', 'Pickle Hub BGC', 'Manila',
    now() + interval '2 days 9 hours', 150, 'All Levels', 12,
    array['coach_mark', 'user_juan'], array['Coach Mark', 'Juan Dela Cruz'], 200.0,
    'Rotate partners every game. Great chance to meet local players and test shots.', 'open'
  ),
  (
    'open_3', 'coach_sarah', 'Coach Sarah', 'coach',
    'Davao Sunday Social Mixer', 'court_davao', 'Davao Smash & Paddle', 'Davao',
    now() + interval '3 days 8 hours', 120, 'Beginner–Intermediate', 8,
    array['coach_sarah'], array['Coach Sarah'], 150.0,
    'Relaxed social doubles! Extra demo paddles available at the desk.', 'open'
  )
on conflict (id) do nothing;

-- 7. SEED SAMPLE ROOM & REQUEST
insert into public.coaching_rooms (
  id, coach_id, coach_name, coach_avatar_url, player_id, player_name, player_avatar_url,
  program_name, start_date, planned_end_date, status, main_goal, secondary_goals,
  training_frequency, total_sessions, latest_evaluation_score
)
values
  (
    'room_1', 'coach_mark', 'Coach Mark',
    null,
    'user_juan', 'Juan Dela Cruz', '', 'Intermediate Tournament Prep',
    now() - interval '14 days', now() + interval '45 days', 'active',
    'Reach 3.5 tournament readiness with consistent 3rd shot drops and NVZ control',
    array['Increase serve depth above 85%', 'Eliminate unforced dinking popups', 'Improve third-shot drop conversion from baseline'],
    '2x per week', 4, 7.2
  )
on conflict (id) do nothing;

insert into public.coaching_requests (
  id, request_type, target_id, target_title, player_id, player_name, player_email,
  coach_id, coach_name, preferred_schedule, skill_level, message, status
)
values
  (
    'req_seed_1', 'coaching', 'coach_mark', '1-on-1 Coaching with Coach Mark',
    'user_juan', 'Juan Dela Cruz', 'juan@email.com', 'coach_mark', 'Coach Mark',
    'Saturdays 9:00 AM - 11:00 AM', 'Intermediate (3.0)',
    'Hi Coach Mark! I want to improve my 3rd shot drop consistency and prepare for an upcoming tournament.', 'pending'
  )
on conflict (id) do nothing;
