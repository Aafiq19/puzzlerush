/// Local ownership keys for SQLite history and pending sync.
///
/// Usernames are immutable in this app. Prefix authenticated keys so a
/// registered username of `guest` cannot collide with guest history.
abstract final class OwnerKeys {
  static const guest = 'guest';

  static String account(String username) => 'user:$username';

  static String fromUsername(String? username) {
    final name = username?.trim() ?? '';
    if (name.isEmpty) {
      return guest;
    }
    return account(name);
  }
}
