class SharedBirthdayInvite {
  const SharedBirthdayInvite({required this.name, required this.date});

  static SharedBirthdayInvite? pending;

  final String name;
  final String date;

  static Uri createLink({required String name, required String date}) =>
      Uri.https('birthday-calendar-57a54.web.app', '/', {
        'name': name.trim(),
        'date': date,
      });

  static SharedBirthdayInvite? fromUri(Uri uri) {
    if (uri.scheme != 'birthdaycalendar' || uri.host != 'add') return null;

    final name = uri.queryParameters['name']?.trim();
    final date = uri.queryParameters['date'];
    if (name == null ||
        name.isEmpty ||
        name.length > 100 ||
        name.contains('/') ||
        date == null) {
      return null;
    }

    final parts = date.split('-');
    if (parts.length != 2) return null;
    final day = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    if (day == null || month == null) return null;

    final parsedDate = DateTime(2000, month, day);
    if (parsedDate.day != day || parsedDate.month != month) return null;

    return SharedBirthdayInvite(name: name, date: date);
  }

  static SharedBirthdayInvite? takePending() {
    final invite = pending;
    pending = null;
    return invite;
  }
}
