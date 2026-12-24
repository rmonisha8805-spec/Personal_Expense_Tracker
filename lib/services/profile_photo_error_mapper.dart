/// Maps Firebase and picker failures in the profile-photo flow to user-safe copy.
class ProfilePhotoErrorMapper {
  const ProfilePhotoErrorMapper._();

  static bool isPickerCancellation(String code) =>
      code == 'cancelled' || code == 'canceled';

  static String forFirebaseFailure({
    required String plugin,
    required String code,
  }) {
    final normalizedCode = code.replaceFirst('storage/', '');
    if (plugin == 'firebase_storage') {
      return switch (normalizedCode) {
        'unauthorized' || 'permission-denied' =>
          'You do not have permission to upload this profile photo.',
        'bucket-not-found' || 'project-not-found' =>
          'Profile photo storage is not set up for this app yet.',
        'retry-limit-exceeded' ||
        'network-request-failed' ||
        'unavailable' ||
        'deadline-exceeded' =>
          'The upload could not finish. Please check your connection and try again.',
        _ => 'Could not upload the profile photo. Please try again.',
      };
    }

    return switch (normalizedCode) {
      'permission-denied' =>
        'Could not connect the photo to your profile. Please try again.',
      'unavailable' || 'network-request-failed' || 'deadline-exceeded' =>
        'Could not save the photo to your profile. Please check your connection.',
      _ => 'Could not save the photo to your profile. Please try again.',
    };
  }
}
