import 'package:flutter_test/flutter_test.dart';
import 'package:seba/features/parent/domain/entities/parent_activity.dart';
import 'package:seba/features/parent/domain/entities/parent_child_details.dart';
import 'package:seba/features/parent/domain/exceptions/parent_registration_exception.dart';
import 'package:seba/features/parent/domain/repositories/parent_authentication_repository.dart';
import 'package:seba/features/parent/domain/usecases/register_parent_use_case.dart';
import 'package:seba/features/parent/domain/entities/child_link.dart';
import 'package:seba/features/parent/domain/repositories/parent_children_repository.dart';
import 'package:seba/features/parent/domain/usecases/parent_children_use_cases.dart';
import 'package:seba/features/parent/domain/entities/parent_session.dart';
import 'package:seba/features/parent/domain/repositories/parent_session_repository.dart';
import 'package:seba/features/parent/domain/usecases/parent_session_use_cases.dart';

void main() {
  test('parent registration maps known authentication failures', () {
    expect(
      ParentRegistrationException.fromAuthCode('email-already-in-use').failure,
      ParentRegistrationFailure.emailAlreadyInUse,
    );
    expect(
      ParentRegistrationException.fromAuthCode('weak-password').failure,
      ParentRegistrationFailure.weakPassword,
    );
    expect(
      ParentRegistrationException.fromAuthCode('invalid-email').failure,
      ParentRegistrationFailure.invalidEmail,
    );
    expect(
      ParentRegistrationException.fromAuthCode('unexpected').failure,
      ParentRegistrationFailure.unknown,
    );
  });

  test('current-session use case returns the signed-in parent', () {
    final session = ParentSession(
      uid: 'parent-1',
      email: 'parent@example.com',
      displayName: 'Parent',
    );
    final repository = _FakeParentSessionRepository(session);

    expect(GetCurrentParentSessionUseCase(repository).call(), same(session));
  });

  test('sign-out use case delegates to repository', () async {
    final repository = _FakeParentSessionRepository(null);

    await SignOutParentUseCase(repository).call();

    expect(repository.signedOut, isTrue);
  });

  test(
    'add-child use case forwards parent identity and student code',
    () async {
      final repository = _FakeParentChildrenRepository();

      await AddChildUseCase(
        repository,
      ).call(parentUid: 'parent-1', studentCode: ' code-1 ');

      expect(repository.parentUid, 'parent-1');
      expect(repository.studentCode, ' code-1 ');
    },
  );

  test('watch-children use case delegates to repository', () {
    final repository = _FakeParentChildrenRepository();

    expect(
      WatchChildrenUseCase(repository).call('parent-1'),
      same(repository.children),
    );
  });

  test('child-detail use case forwards teacher and student ids', () async {
    final repository = _FakeParentChildrenRepository();

    await GetChildDetailsUseCase(
      repository,
    ).call(teacherId: 'teacher-1', studentId: 'student-1');

    expect(repository.detailsTeacherId, 'teacher-1');
    expect(repository.detailsStudentId, 'student-1');
  });

  test('activity use case delegates teacher and student ids', () {
    final repository = _FakeParentChildrenRepository();

    expect(
      WatchParentActivitiesUseCase(
        repository,
      ).call(teacherId: 'teacher-1', studentId: 'student-1'),
      same(repository.activities),
    );
    expect(repository.activitiesTeacherId, 'teacher-1');
    expect(repository.activitiesStudentId, 'student-1');
  });

  test('registration use case forwards parent details', () async {
    final repository = _FakeParentAuthenticationRepository();

    await RegisterParentUseCase(
      repository,
    ).call(name: 'Parent', email: ' parent@example.com ', password: 'secret');

    expect(repository.name, 'Parent');
    expect(repository.email, ' parent@example.com ');
    expect(repository.password, 'secret');
  });
}

class _FakeParentChildrenRepository implements ParentChildrenRepository {
  final children = Stream<List<ChildLink>>.value(const []);
  final activities = Stream<List<ParentActivity>>.value(const []);
  String? parentUid;
  String? studentCode;
  String? detailsTeacherId;
  String? detailsStudentId;
  String? activitiesTeacherId;
  String? activitiesStudentId;

  @override
  Future<void> addChild({
    required String parentUid,
    required String studentCode,
  }) async {
    this.parentUid = parentUid;
    this.studentCode = studentCode;
  }

  @override
  Stream<List<ChildLink>> watchChildren(String parentUid) => children;

  @override
  Future<ParentChildDetails> getChildDetails({
    required String teacherId,
    required String studentId,
  }) async {
    detailsTeacherId = teacherId;
    detailsStudentId = studentId;
    return const ParentChildDetails(
      studentName: 'Student',
      teacherName: 'Teacher',
      groupIds: [],
      groups: [],
    );
  }

  @override
  Stream<List<ParentActivity>> watchActivities({
    required String teacherId,
    required String studentId,
  }) {
    activitiesTeacherId = teacherId;
    activitiesStudentId = studentId;
    return activities;
  }

  @override
  Future<void> removeChild({
    required String parentUid,
    required String childDocumentId,
  }) async {}
}

class _FakeParentAuthenticationRepository
    implements ParentAuthenticationRepository {
  String? name;
  String? email;
  String? password;

  @override
  Future<void> registerParent({
    required String name,
    required String email,
    required String password,
  }) async {
    this.name = name;
    this.email = email;
    this.password = password;
  }
}

class _FakeParentSessionRepository implements ParentSessionRepository {
  _FakeParentSessionRepository(this.currentSession);

  @override
  final ParentSession? currentSession;
  bool signedOut = false;

  @override
  Future<void> signOut() async {
    signedOut = true;
  }
}
