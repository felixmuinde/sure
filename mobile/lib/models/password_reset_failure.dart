/// Why a password reset call failed. Screens turn this into a translated
/// message instead of showing the server's English text.
enum PasswordResetFailure {
  /// Password features are turned off on the server.
  disabled,

  /// The server is too old to have the password reset API.
  unsupported,
  passwordRejected,
  invalidLink,
  rateLimited,
  network,
  generic,
}
