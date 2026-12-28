import 'package:emergency_contact_system/services/calling_service.dart';
import 'package:emergency_contact_system/services/phone_validator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PhoneValidator', () {
    test('accepts valid international, local, and short numbers', () {
      expect(PhoneValidator.validate('+91 98765 43210'), isNull);
      expect(PhoneValidator.validate('(555) 234-5678'), isNull);
      expect(PhoneValidator.validate('108'), isNull);
    });

    test('allows blank optional numbers', () {
      expect(PhoneValidator.validate('', required: false), isNull);
      expect(PhoneValidator.validate('   ', required: false), isNull);
    });

    test('rejects invalid phone inputs', () {
      expect(PhoneValidator.validate('', required: true), isNotNull);
      expect(PhoneValidator.validate('12'), isNotNull);
      expect(PhoneValidator.validate('hello'), isNotNull);
      expect(PhoneValidator.validate('12345678901234567'), isNotNull);
    });

    test('normalizes dialable strings', () {
      expect(PhoneValidator.toDialable('+91 98765-43210'), '+919876543210');
      expect(PhoneValidator.toDialable('(555) 234-5678'), '5552345678');
    });
  });

  group('CallingService URI builder', () {
    final service = CallingService();

    test('builds tel URI for dialer, tel link, and voip app', () {
      expect(
        service.buildDialUri(
          phoneNumber: '+1 (555) 234-5678',
          callingMethod: 'TEL_LINK',
        ),
        'tel:+15552345678',
      );
      expect(
        service.buildDialUri(
          phoneNumber: '555-0100',
          callingMethod: 'NATIVE_DIALER',
        ),
        'tel:5550100',
      );
    });

    test('builds sip URI using configured prefix', () {
      expect(
        service.buildDialUri(
          phoneNumber: '+91 98765 43210',
          callingMethod: 'SIP_URI',
          sipPrefix: 'sip:',
        ),
        'sip:+919876543210',
      );
    });

    test('validates conference bridge link schemes and formats invite text', () {
      expect(CallingService.validateConferenceLink(''), isNull);
      expect(
        CallingService.validateConferenceLink('https://meet.jit.si/kawach-1'),
        isNull,
      );
      expect(
        CallingService.validateConferenceLink('sip:family@pbx.local'),
        isNull,
      );
      expect(
        CallingService.validateConferenceLink('tel:+15550100000'),
        isNull,
      );
      expect(
        CallingService.validateConferenceLink('javascript:alert(1)'),
        isNotNull,
      );

      final invite = service.buildConferenceInviteText(
        groupName: 'Family',
        conferenceLink: 'https://meet.jit.si/kawach-family',
        members: const [(name: 'Alice', phoneNumber: '+1 555 111 0001')],
      );
      expect(invite, contains('Kawach 360'));
      expect(invite, contains('https://meet.jit.si/kawach-family'));
      expect(invite, contains('Alice: +1 555 111 0001'));
    });

    test('builds platform-specific group SMS URIs for Android and iOS', () {
      final androidUri = service.buildGroupSmsUri(
        phoneNumbers: ['+1 (555) 111-0001', '+1 555 222 0002'],
        body: 'EMERGENCY — Kawach 360',
        platform: 'ANDROID',
      );
      expect(androidUri, startsWith('sms:+15551110001,+15552220002?body='));

      final iosUri = service.buildGroupSmsUri(
        phoneNumbers: ['+1 (555) 111-0001', '+1 555 222 0002'],
        body: 'EMERGENCY — Kawach 360',
        platform: 'IOS',
      );
      expect(
        iosUri,
        startsWith('sms://open?addresses=+15551110001,+15552220002&body='),
      );

      final iosSingleUri = service.buildGroupSmsUri(
        phoneNumbers: ['+1 (555) 111-0001'],
        body: 'Want help!',
        platform: 'IOS',
      );
      expect(iosSingleUri, startsWith('sms:+15551110001&body='));
    });
  });
}
