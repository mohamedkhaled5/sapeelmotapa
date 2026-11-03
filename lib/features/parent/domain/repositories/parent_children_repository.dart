import 'package:seba/features/parent/domain/entities/child_link.dart';

abstract interface class ParentChildrenRepository {
  Future<void> addChild({
    required String parentUid,
    required String studentCode,
  });

  Stream<List<ChildLink>> watchChildren(String parentUid);

  Future<void> removeChild({
    required String parentUid,
    required String childDocumentId,
  });
}
