/// Application-wide constants, enums, and string constants.
library;

class AppConstants {
  static const String appName = 'PickleTrack';
  static const String appTagline = 'Train. Track. Improve.';
  static const String appMotto = 'Better Players Build Better Games';

  // Supabase PostgreSQL Table Names
  static const String tableUsers = 'users';
  static const String tableCoachProfiles = 'coach_profiles';
  static const String tableCourts = 'courts';
  static const String tableCoachingRooms = 'coaching_rooms';
  static const String tableInvitations = 'invitations';
  static const String tableEvaluations = 'evaluations';
  static const String tableDrills = 'drills';
  static const String tableTrainingPrograms = 'training_programs';
  static const String tableDrillAssignments = 'drill_assignments';
  static const String tableTrainingSessions = 'training_sessions';
  static const String tableDrillResults = 'drill_results';
  static const String tableCoachFeedback = 'coach_feedback';
  static const String tableActivityItems = 'activity_items';
  static const String tableCoachingSessionListings = 'coaching_session_listings';
  static const String tableCoachingRequests = 'coaching_requests';
  static const String tableMatches = 'matches';
  static const String tableOpenPlaySessions = 'open_play_sessions';
  static const String tableCourtBookings = 'court_bookings';
  static const String tableCourtApplications = 'court_applications';
  static const String tableRoomMessages = 'room_messages';
}

/// User roles
enum UserRole {
  player,
  coach;

  String get displayName {
    switch (this) {
      case UserRole.player:
        return 'Player';
      case UserRole.coach:
        return 'Coach';
    }
  }

  static UserRole fromString(String? value) {
    if (value?.toLowerCase() == 'coach') return UserRole.coach;
    return UserRole.player;
  }
}

/// Player skill levels
enum PlayerLevel {
  notEvaluated('Not yet evaluated'),
  beginner('Beginner'),
  developing('Developing'),
  intermediate('Intermediate'),
  advanced('Advanced');

  final String label;
  const PlayerLevel(this.label);

  static PlayerLevel fromString(String? value) {
    if (value == null || value.isEmpty) return PlayerLevel.notEvaluated;
    switch (value.toLowerCase()) {
      case 'beginner':
        return PlayerLevel.beginner;
      case 'developing':
        return PlayerLevel.developing;
      case 'intermediate':
        return PlayerLevel.intermediate;
      case 'advanced':
        return PlayerLevel.advanced;
      default:
        return PlayerLevel.notEvaluated;
    }
  }
}

/// Invitation status
enum InvitationStatus {
  pending('Pending'),
  accepted('Accepted'),
  declined('Declined'),
  cancelled('Cancelled');

  final String label;
  const InvitationStatus(this.label);

  static InvitationStatus fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'accepted':
        return InvitationStatus.accepted;
      case 'declined':
        return InvitationStatus.declined;
      case 'cancelled':
        return InvitationStatus.cancelled;
      case 'pending':
      default:
        return InvitationStatus.pending;
    }
  }
}

/// Coaching room status
enum CoachingRoomStatus {
  active('Active'),
  completed('Completed'),
  archived('Archived');

  final String label;
  const CoachingRoomStatus(this.label);

  static CoachingRoomStatus fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'completed':
        return CoachingRoomStatus.completed;
      case 'archived':
        return CoachingRoomStatus.archived;
      case 'active':
      default:
        return CoachingRoomStatus.active;
    }
  }
}

/// Attendance status for court sessions
enum AttendanceStatus {
  present('Present'),
  absent('Absent'),
  late('Late'),
  excused('Excused');

  final String label;
  const AttendanceStatus(this.label);

  static AttendanceStatus fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'absent':
        return AttendanceStatus.absent;
      case 'late':
        return AttendanceStatus.late;
      case 'excused':
        return AttendanceStatus.excused;
      case 'present':
      default:
        return AttendanceStatus.present;
    }
  }
}

/// Session schedule status
enum SessionStatus {
  scheduled('Scheduled'),
  completed('Completed'),
  cancelled('Cancelled');

  final String label;
  const SessionStatus(this.label);

  static SessionStatus fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'completed':
        return SessionStatus.completed;
      case 'cancelled':
        return SessionStatus.cancelled;
      case 'scheduled':
      default:
        return SessionStatus.scheduled;
    }
  }
}

/// Drill difficulty level
enum DrillDifficulty {
  beginner('Beginner'),
  intermediate('Intermediate'),
  advanced('Advanced');

  final String label;
  const DrillDifficulty(this.label);

  static DrillDifficulty fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'advanced':
        return DrillDifficulty.advanced;
      case 'intermediate':
        return DrillDifficulty.intermediate;
      case 'beginner':
      default:
        return DrillDifficulty.beginner;
    }
  }
}

/// Activity feed event types
enum ActivityType {
  invitationAccepted('Invitation Accepted'),
  programAssigned('Training Program Assigned'),
  sessionRecorded('Training Session Recorded'),
  drillResultsAdded('Drill Results Added'),
  evaluationUpdated('Evaluation Updated'),
  feedbackAdded('Coach Feedback Added'),
  playerLevelUpdated('Player Level Updated'),
  roomCreated('Coaching Room Created'),
  programCompleted('Coaching Program Completed'),
  soloDrillLogged('Solo Drill Practiced'),
  matchLogged('Match Logged'),
  openPlayJoined('Open Play Joined');

  final String title;
  String get label => title;
  const ActivityType(this.title);

  static ActivityType fromString(String? value) {
    for (final type in ActivityType.values) {
      if (type.name == value || type.title == value) return type;
    }
    return ActivityType.sessionRecorded;
  }
}
