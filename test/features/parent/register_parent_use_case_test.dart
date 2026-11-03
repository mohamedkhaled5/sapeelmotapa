import 'package:flutter_test/flutter_test.dart';
import 'package:seba/features/parent/domain/repositories/parent_authentication_repository.dart';
import 'package:seba/features/parent/domain/usecases/register_parent_use_case.dart';
import 'package:seba/features/parent/domain/entities/child_link.dart';
import 'package:seba/features/parent/domain/repositories/parent_children_repository.dart';
import 'package:seba/features/parent/domain/usecases/parent_children_use_cases.dart';

void main() {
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
  String? parentUid;
  String? studentCode;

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
