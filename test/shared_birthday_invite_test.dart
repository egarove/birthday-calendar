import 'package:flutter_test/flutter_test.dart';
import 'package:birthday_calendar/services/shared_birthday_invite.dart';

void main() {
  test('invite link preserves an encoded name and date', () {
    final link = SharedBirthdayInvite.createLink(
      name: 'Ana María',
      date: '05-08',
    );

    expect(link.scheme, 'https');
    expect(link.host, 'birthday-calendar-57a54.web.app');

    expect(link.queryParameters['name'], 'Ana María');
    expect(link.queryParameters['date'], '05-08');
  });

  test(
    'invite parser accepts the app deep link produced by the hosting page',
    () {
      final invite = SharedBirthdayInvite.fromUri(
        Uri.parse('birthdaycalendar://add?name=Ana%20Mar%C3%ADa&date=05-08'),
      );

      expect(invite?.name, 'Ana María');
      expect(invite?.date, '05-08');
    },
  );

  test('invite parser rejects invalid scheme and calendar dates', () {
    expect(
      SharedBirthdayInvite.fromUri(
        Uri.parse('https://example.com/add?name=Ana&date=05-08'),
      ),
      isNull,
    );
    expect(
      SharedBirthdayInvite.fromUri(
        Uri.parse('birthdaycalendar://add?name=Ana&date=31-02'),
      ),
      isNull,
    );
  });
}
