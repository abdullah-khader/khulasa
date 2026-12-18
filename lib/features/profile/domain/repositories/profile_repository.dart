import '../entities/user_profile.dart';

abstract class ProfileRepository {
  Future<UserProfile> getProfile();

  Future<List<ProfileNote>> getFavorites();

  Future<void> updateProfile({
    required String userId,
    required String fullName,
    required String? universityId,
    required String? collegeId,
  });
}
