class UserProfile {
  final String id;
  final String fullName;
  final String email;
  final String? universityId;
  final String? collegeId;
  final List<University> universities;
  final List<College> colleges;
  final List<ProfileNote> notes;
  final List<ProfileNote> favorites;

  const UserProfile({
    required this.id,
    required this.fullName,
    required this.email,
    required this.universityId,
    required this.collegeId,
    required this.universities,
    required this.colleges,
    required this.notes,
    required this.favorites,
  });
}

class University {
  final String id;
  final String name;

  const University({required this.id, required this.name});
}

class College {
  final String id;
  final String universityId;
  final String name;

  const College({
    required this.id,
    required this.universityId,
    required this.name,
  });
}

class ProfileNote {
  final String id;
  final String title;
  final String courseId;
  final String courseName;
  final String status;

  const ProfileNote({
    required this.id,
    required this.title,
    required this.courseId,
    required this.courseName,
    required this.status,
  });
}
