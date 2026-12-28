import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'phone_validator.dart';

class CallLaunchResult {
  final bool launched;
  final String status;
  final String message;

  const CallLaunchResult({
    required this.launched,
    required this.status,
    required this.message,
  });
}

class CallingService {
  /// Builds the platform-appropriate calling URI for ONE contact number.
  String buildDialUri({
    required String phoneNumber,
    required String callingMethod,
    String sipPrefix = 'sip:',
  }) {
    final dialable = PhoneValidator.toDialable(phoneNumber);
    switch (callingMethod.toUpperCase()) {
      case 'SIP_URI':
        final prefix = (sipPrefix.endsWith(':') || sipPrefix.endsWith('/'))
            ? sipPrefix
            : '$sipPrefix:';
        return '$prefix$dialable';
      case 'MANUAL_COPY':
        return dialable;
      case 'NATIVE_DIALER':
      case 'TEL_LINK':
      case 'VOIP_APP':
      default:
        return 'tel:$dialable';
    }
  }

  /// Launches an individual call handoff using the OS/browser handler.
  /// Never calls multiple contacts or dials automatically.
  Future<CallLaunchResult> launchSingleCall({
    required String dialUri,
    required String phoneNumber,
    required String callingMethod,
  }) async {
    if (callingMethod.toUpperCase() == 'MANUAL_COPY') {
      await Clipboard.setData(ClipboardData(text: phoneNumber));
      return const CallLaunchResult(
        launched: true,
        status: 'HANDED_OFF',
        message: 'Phone number copied to clipboard for manual dialing.',
      );
    }

    final uri = Uri.tryParse(dialUri);
    if (uri == null) {
      return const CallLaunchResult(
        launched: false,
        status: 'FAILED',
        message: 'Could not construct a valid calling URI.',
      );
    }

    try {
      final supported = await canLaunchUrl(uri);
      if (!supported) {
        await Clipboard.setData(ClipboardData(text: phoneNumber));
        return CallLaunchResult(
          launched: false,
          status: 'UNSUPPORTED',
          message:
              'No calling app registered for $callingMethod on this device. Number copied to clipboard.',
        );
      }

      final didLaunch = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (didLaunch) {
        return CallLaunchResult(
          launched: true,
          status: 'HANDED_OFF',
          message:
              'Dialer opened ($callingMethod). Call completion is not auto-verified by this device.',
        );
      }

      return const CallLaunchResult(
        launched: false,
        status: 'FAILED',
        message: 'Calling handler did not accept the request.',
      );
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: phoneNumber));
      return const CallLaunchResult(
        launched: false,
        status: 'UNSUPPORTED',
        message:
            'Calling is unavailable on this device right now. Number copied to clipboard.',
      );
    }
  }

  /// Validates an optional conference bridge / room link.
  /// Allows only safe calling/meeting URI schemes.
  static String? validateConferenceLink(String? raw) {
    final trimmed = (raw ?? '').trim();
    if (trimmed.isEmpty) return null;
    final lower = trimmed.toLowerCase();
    if (lower.startsWith('https://') ||
        lower.startsWith('http://') ||
        lower.startsWith('sip:') ||
        lower.startsWith('sips:') ||
        lower.startsWith('tel:')) {
      return null;
    }
    return 'Start with https://, http://, sip:, sips:, or tel:';
  }

  /// Determines the calling method label for a conference bridge link.
  String methodForConferenceLink(String link) {
    final lower = link.trim().toLowerCase();
    if (lower.startsWith('sip:') || lower.startsWith('sips:')) {
      return 'SIP_URI';
    }
    if (lower.startsWith('tel:')) {
      return 'TEL_LINK';
    }
    return 'VOIP_APP';
  }

  /// Formats a ready-to-share emergency conference invite containing the room
  /// link and the manually stored contact numbers in that group.
  String buildConferenceInviteText({
    required String groupName,
    required String conferenceLink,
    required List<({String name, String phoneNumber})> members,
  }) {
    final buffer = StringBuffer()
      ..writeln('Kawach 360 — Emergency Group Conference ($groupName)')
      ..writeln('Join link / bridge: $conferenceLink');
    if (members.isNotEmpty) {
      buffer.writeln('Group members:');
      for (final m in members) {
        buffer.writeln('- ${m.name}: ${m.phoneNumber}');
      }
    }
    return buffer.toString().trim();
  }

  /// Copies the invite text and launches the user-configured conference bridge
  /// link in a single action. Never dials multiple PSTN numbers automatically.
  Future<CallLaunchResult> launchConferenceBridge({
    required String conferenceLink,
    required String inviteText,
  }) async {
    await Clipboard.setData(ClipboardData(text: inviteText));

    final trimmed = conferenceLink.trim();
    final validationError = validateConferenceLink(trimmed);
    if (validationError != null) {
      return CallLaunchResult(
        launched: false,
        status: 'FAILED',
        message: 'Invalid conference link ($validationError).',
      );
    }

    final uri = Uri.tryParse(trimmed);
    if (uri == null) {
      return const CallLaunchResult(
        launched: false,
        status: 'FAILED',
        message: 'Could not parse conference link. Invite copied to clipboard.',
      );
    }

    try {
      final supported = await canLaunchUrl(uri);
      if (!supported) {
        return const CallLaunchResult(
          launched: false,
          status: 'UNSUPPORTED',
          message:
              'No handler for this link on this device. Group invite & link copied to clipboard.',
        );
      }
      final didLaunch = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (didLaunch) {
        return const CallLaunchResult(
          launched: true,
          status: 'HANDED_OFF',
          message: 'Conference bridge opened and group invite copied to clipboard.',
        );
      }
      return const CallLaunchResult(
        launched: false,
        status: 'FAILED',
        message:
            'Could not open conference bridge automatically. Invite copied to clipboard.',
      );
    } catch (_) {
      return const CallLaunchResult(
        launched: false,
        status: 'UNSUPPORTED',
        message:
            'Conference launch unavailable here. Group invite & link copied to clipboard.',
      );
    }
  }

  /// Builds a platform-correct native Group SMS URI pre-filled with all group
  /// phone numbers and an emergency message body.
  String buildGroupSmsUri({
    required List<String> phoneNumbers,
    required String body,
    required String platform,
  }) {
    final cleaned = phoneNumbers
        .map(PhoneValidator.toDialable)
        .where((n) => n.isNotEmpty)
        .toList();
    final recipients = cleaned.join(',');
    final encodedBody = Uri.encodeComponent(body);
    if (platform.toUpperCase() == 'IOS') {
      if (cleaned.length == 1) {
        return 'sms:${cleaned.first}&body=$encodedBody';
      }
      return 'sms://open?addresses=$recipients&body=$encodedBody';
    }
    return 'sms:$recipients?body=$encodedBody';
  }

  /// Copies the group SMS text to clipboard and opens the native SMS composer
  /// pre-filled with all numbers in the group so the user can send in one tap.
  Future<CallLaunchResult> launchGroupSms({
    required List<String> phoneNumbers,
    required String body,
    required String platform,
  }) async {
    await Clipboard.setData(ClipboardData(text: body));
    if (phoneNumbers.isEmpty) {
      return const CallLaunchResult(
        launched: false,
        status: 'FAILED',
        message: 'Add contacts to this group before sending a group SMS.',
      );
    }

    final uriString = buildGroupSmsUri(
      phoneNumbers: phoneNumbers,
      body: body,
      platform: platform,
    );
    final uri = Uri.tryParse(uriString);
    if (uri == null) {
      return const CallLaunchResult(
        launched: false,
        status: 'FAILED',
        message: 'Could not build SMS URI. Message copied to clipboard.',
      );
    }

    try {
      final supported = await canLaunchUrl(uri);
      if (!supported) {
        return const CallLaunchResult(
          launched: false,
          status: 'UNSUPPORTED',
          message:
              'No SMS app available on this device. Group message & numbers copied to clipboard.',
        );
      }
      final didLaunch = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (didLaunch) {
        return CallLaunchResult(
          launched: true,
          status: 'HANDED_OFF',
          message:
              'Opened SMS composer for ${phoneNumbers.length} recipient(s). Review and tap Send.',
        );
      }
      return const CallLaunchResult(
        launched: false,
        status: 'FAILED',
        message:
            'Could not open SMS composer. Group message copied to clipboard.',
      );
    } catch (_) {
      return const CallLaunchResult(
        launched: false,
        status: 'UNSUPPORTED',
        message:
            'SMS launch unavailable here. Group message copied to clipboard.',
      );
    }
  }
}
