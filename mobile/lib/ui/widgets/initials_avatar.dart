import 'player_avatar.dart';

/// Back-compat wrapper. Initials remain available via [Initials].
class InitialsAvatar extends PlayerAvatar {
  const InitialsAvatar({super.key, required String name, super.size = 72})
    : super(seed: name, idle: true);
}
