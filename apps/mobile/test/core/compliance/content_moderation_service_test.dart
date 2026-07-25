import 'package:flutter_test/flutter_test.dart';
import 'package:forgecircle_mobile/core/compliance/content_moderation_service.dart';

void main() {
  group('ReportableContentType', () {
    test('fromLabel maps all 6 types correctly', () {
      expect(
        ReportableContentType.fromLabel('user'),
        ReportableContentType.user,
      );
      expect(
        ReportableContentType.fromLabel('group_post'),
        ReportableContentType.groupPost,
      );
      expect(
        ReportableContentType.fromLabel('message'),
        ReportableContentType.message,
      );
      expect(
        ReportableContentType.fromLabel('event'),
        ReportableContentType.event,
      );
      expect(
        ReportableContentType.fromLabel('job'),
        ReportableContentType.job,
      );
      expect(
        ReportableContentType.fromLabel('group'),
        ReportableContentType.group,
      );
    });

    test('fromLabel throws for unknown type', () {
      expect(
        () => ReportableContentType.fromLabel('unknown'),
        throwsArgumentError,
      );
    });

    test('label round-trips through fromLabel', () {
      for (final type in ReportableContentType.values) {
        expect(ReportableContentType.fromLabel(type.label), type);
      }
    });
  });

  group('ReportReason', () {
    test('fromLabel maps all 9 reasons correctly', () {
      expect(ReportReason.fromLabel('spam'), ReportReason.spam);
      expect(
        ReportReason.fromLabel('harassment'),
        ReportReason.harassment,
      );
      expect(
        ReportReason.fromLabel('hate_speech'),
        ReportReason.hateSpeech,
      );
      expect(ReportReason.fromLabel('violence'), ReportReason.violence);
      expect(ReportReason.fromLabel('self_harm'), ReportReason.selfHarm);
      expect(
        ReportReason.fromLabel('sexual_content'),
        ReportReason.sexualContent,
      );
      expect(
        ReportReason.fromLabel('misinformation'),
        ReportReason.misinformation,
      );
      expect(
        ReportReason.fromLabel('illegal_content'),
        ReportReason.illegalContent,
      );
      expect(ReportReason.fromLabel('other'), ReportReason.other);
    });

    test('fromLabel returns other for unknown', () {
      expect(ReportReason.fromLabel('unknown'), ReportReason.other);
    });

    test('label round-trips through fromLabel', () {
      for (final reason in ReportReason.values) {
        expect(ReportReason.fromLabel(reason.label), reason);
      }
    });

    test('displayName returns human-readable name', () {
      expect(ReportReason.spam.displayName, 'Spam');
      expect(ReportReason.harassment.displayName, 'Harassment or Bullying');
      expect(ReportReason.hateSpeech.displayName, 'Hate Speech');
      expect(ReportReason.violence.displayName, 'Violence or Threats');
      expect(ReportReason.selfHarm.displayName, 'Self-Harm');
      expect(ReportReason.sexualContent.displayName, 'Sexual Content');
      expect(ReportReason.misinformation.displayName, 'Misinformation');
      expect(ReportReason.illegalContent.displayName, 'Illegal Content');
      expect(ReportReason.other.displayName, 'Other');
    });
  });

  group('ReportStatus', () {
    test('fromLabel maps all 5 statuses correctly', () {
      expect(ReportStatus.fromLabel('pending'), ReportStatus.pending);
      expect(
        ReportStatus.fromLabel('under_review'),
        ReportStatus.underReview,
      );
      expect(
        ReportStatus.fromLabel('action_taken'),
        ReportStatus.actionTaken,
      );
      expect(ReportStatus.fromLabel('dismissed'), ReportStatus.dismissed);
      expect(ReportStatus.fromLabel('escalated'), ReportStatus.escalated);
    });

    test('fromLabel returns pending for unknown', () {
      expect(ReportStatus.fromLabel('unknown'), ReportStatus.pending);
    });

    test('label round-trips through fromLabel', () {
      for (final status in ReportStatus.values) {
        expect(ReportStatus.fromLabel(status.label), status);
      }
    });
  });

  group('ContentReport', () {
    test('fromMap parses all fields correctly', () {
      final map = {
        'id': 'r1',
        'reporter_id': 'u1',
        'content_type': 'group_post',
        'content_id': 'gp1',
        'reason': 'spam',
        'status': 'pending',
        'created_at': '2026-07-25T10:00:00Z',
        'description': 'This is spam',
        'reviewed_at': null,
        'reviewed_by': null,
        'action_taken': null,
      };

      final report = ContentReport.fromMap(map);

      expect(report.id, 'r1');
      expect(report.reporterId, 'u1');
      expect(report.contentType, ReportableContentType.groupPost);
      expect(report.contentId, 'gp1');
      expect(report.reason, ReportReason.spam);
      expect(report.status, ReportStatus.pending);
      expect(report.description, 'This is spam');
      expect(report.reviewedAt, isNull);
    });
  });

  group('BlockedUser', () {
    test('fromMap parses all fields correctly', () {
      final map = {
        'id': 'b1',
        'blocker_id': 'u1',
        'blocked_id': 'u2',
        'blocked_at': '2026-07-25T10:00:00Z',
      };

      final blocked = BlockedUser.fromMap(map);

      expect(blocked.id, 'b1');
      expect(blocked.blockerId, 'u1');
      expect(blocked.blockedId, 'u2');
    });
  });

  group('ModerationException', () {
    test('contains the message', () {
      const exception = ModerationException('Test error');
      expect(exception.message, 'Test error');
    });

    test('toString contains the message', () {
      const exception = ModerationException('Test error');
      expect(exception.toString(), contains('Test error'));
      expect(exception.toString(), contains('ModerationException'));
    });
  });
}
