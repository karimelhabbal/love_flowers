/// Typed authentication cases that need distinct UI behaviour.
///
/// These live in the domain layer so Cubits never inspect Supabase strings.
class ProfileMissingException implements Exception {
  const ProfileMissingException();

  @override
  String toString() => 'Signed-in account has no profile row';
}

class EmailConfirmationRequiredException implements Exception {
  const EmailConfirmationRequiredException(this.email);

  final String email;

  @override
  String toString() => 'Email confirmation required for $email';
}
