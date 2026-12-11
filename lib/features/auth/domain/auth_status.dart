/// Estado de la sesión del usuario.
enum AuthStatus {
  signedOut,
  signedIn,

  /// Abrió un enlace de invitación o de recuperación: debe crear contraseña.
  needsPassword,
}
