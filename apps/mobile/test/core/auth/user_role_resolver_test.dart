import 'package:flutter_test/flutter_test.dart';
import 'package:forgecircle_mobile/core/auth/user_role_resolver.dart';
import 'package:forgecircle_mobile/features/auth/user_role.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Minimal fake [User] that lets us set userMetadata for role tests.
// ignore: avoid_implementing_value_types
class _FakeUser implements User {
  _FakeUser(this._metadata);

  final Map<String, dynamic> _metadata;

  @override
  Map<String, dynamic> get userMetadata => _metadata;

  // The rest of the User interface is not needed for these tests.
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('UserRoleResolver.resolve', () {
    test('returns alumni when user is null', () {
      expect(UserRoleResolver.resolve(null), UserRole.alumni);
    });

    test('returns the role from userMetadata', () {
      final user = _FakeUser({'role': 'student'});
      expect(UserRoleResolver.resolve(user), UserRole.student);
    });

    test('returns placement_officer from userMetadata', () {
      final user = _FakeUser({'role': 'placement_officer'});
      expect(UserRoleResolver.resolve(user), UserRole.placementOfficer);
    });

    test('returns employer from userMetadata', () {
      final user = _FakeUser({'role': 'employer'});
      expect(UserRoleResolver.resolve(user), UserRole.employer);
    });

    test('returns admin from userMetadata', () {
      final user = _FakeUser({'role': 'admin'});
      expect(UserRoleResolver.resolve(user), UserRole.admin);
    });

    test('returns super_admin from userMetadata', () {
      final user = _FakeUser({'role': 'super_admin'});
      expect(UserRoleResolver.resolve(user), UserRole.superAdmin);
    });

    test('falls back to alumni when role is null', () {
      final user = _FakeUser({});
      expect(UserRoleResolver.resolve(user), UserRole.alumni);
    });

    test('falls back to alumni for unknown role string', () {
      final user = _FakeUser({'role': 'super_admin_typo'});
      expect(UserRoleResolver.resolve(user), UserRole.alumni);
    });
  });

  group('UserRoleResolver.dashboardPathFor', () {
    test('alumni → /alumni', () {
      expect(UserRoleResolver.dashboardPathFor(UserRole.alumni), '/alumni');
    });

    test('student → /student', () {
      expect(UserRoleResolver.dashboardPathFor(UserRole.student), '/student');
    });

    test('placement_officer → /placement-officer', () {
      expect(
        UserRoleResolver.dashboardPathFor(UserRole.placementOfficer),
        '/placement-officer',
      );
    });

    test('employer → /employer', () {
      expect(UserRoleResolver.dashboardPathFor(UserRole.employer), '/employer');
    });

    test('admin → /admin', () {
      expect(UserRoleResolver.dashboardPathFor(UserRole.admin), '/admin');
    });

    test('super_admin → /super-admin', () {
      expect(
        UserRoleResolver.dashboardPathFor(UserRole.superAdmin),
        '/super-admin',
      );
    });
  });

  group('UserRoleResolver.dashboardPathForUser', () {
    test('resolves role then maps to path', () {
      final user = _FakeUser({'role': 'student'});
      expect(UserRoleResolver.dashboardPathForUser(user), '/student');
    });

    test('falls back to /alumni for null user', () {
      expect(UserRoleResolver.dashboardPathForUser(null), '/alumni');
    });
  });
}
