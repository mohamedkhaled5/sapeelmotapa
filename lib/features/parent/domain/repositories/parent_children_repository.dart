import 'package:seba/features/parent/domain/entities/child_link.dart';
import 'package:seba/features/parent/domain/entities/parent_activity.dart';
import 'package:seba/features/parent/domain/entities/parent_child_details.dart';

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

  Future<ParentChildDetails> getChildDetails({
    required String teacherId,
    required String studentId,
  });

  Stream<List<ParentActivity>> watchActivities({
    required String teacherId,
    required String studentId,
  });
}
