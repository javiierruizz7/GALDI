/// Reglas del @nickname (las mismas que la base de datos).
library;

enum NicknameCheck { ok, tooShort, tooLong, invalidChars, reserved }

/// Misma lista que `public.is_reserved_nickname` en
/// supabase/migrations/20261211000001_nickname_vehicle.sql.
const reservedNicknames = <String>[
  'admin',
  'administrator',
  'galdi',
  'soporte',
  'support',
  'moderador',
  'moderator',
  'root',
  'system',
  'sistema',
  'staff',
  'anonimo',
  'anonymous',
  'null',
];

final _allowed = RegExp(r'^[A-Za-z0-9_]+$');

NicknameCheck validateNickname(String raw) {
  final nick = raw.trim();
  if (nick.length < 3) return NicknameCheck.tooShort;
  if (nick.length > 20) return NicknameCheck.tooLong;
  if (!_allowed.hasMatch(nick)) return NicknameCheck.invalidChars;
  if (reservedNicknames.contains(nick.toLowerCase())) {
    return NicknameCheck.reserved;
  }
  return NicknameCheck.ok;
}
