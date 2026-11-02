/// Short actionable hint per Firebase Storage error code, shown next to
/// the code in listing photo-upload failure snackbars.
///
/// Shared by the owner and agent upload flows so the guidance stays
/// identical everywhere photos are posted.
String photoHintForStorageCode(String code) {
  switch (code) {
    case 'unauthorized':
      return 'Check Storage rules / App Check enforcement.';
    case 'bucket-not-found':
    case 'project-not-found':
      return 'Storage bucket may not be provisioned.';
    case 'quota-exceeded':
      return 'Storage quota exceeded.';
    case 'canceled':
    case 'retry-limit-exceeded':
      return 'Network issue — please retry.';
    default:
      return 'Please try again.';
  }
}
