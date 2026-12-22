import 'package:flutter_test/flutter_test.dart';
import 'package:birthday_calendar/services/shared_birthday_invite.dart';

void main() {
  test('invite link preserves an encoded name and date', () {
    final link = SharedBirthdayInvite.createLink(
      name: 'Ana María',
      date: '05-08',
    );

    final invite = SharedBirthdayInvite.fromUri(link);

    expect(invite?.name, 'Ana María');
    expect(invite?.date, '05-08');
  });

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
