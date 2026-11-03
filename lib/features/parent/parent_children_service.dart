import 'package:seba/features/parent/domain/entities/child_link.dart';
import 'package:seba/features/parent/domain/entities/parent_activity.dart';
import 'package:seba/features/parent/domain/entities/parent_child_details.dart';
import 'package:seba/features/parent/parent_children_dependencies.dart';

export 'package:seba/features/parent/domain/entities/child_link.dart';

class ParentChildrenService {
  const ParentChildrenService({required this.parentUid});

  final String parentUid;

  Future<void> addChild({required String studentCode}) {
    return ParentChildrenDependencies.addChild(
      parentUid: parentUid,
      studentCode: studentCode,
    );
  }

  Stream<List<ChildLink>> childrenStream() {
    return ParentChildrenDependencies.watchChildren(parentUid);
  }

  Future<void> removeChild(String childDocId) {
    return ParentChildrenDependencies.removeChild(
      parentUid: parentUid,
      childDocumentId: childDocId,
    );
  }

  Future<ParentChildDetails> getChildDetails({
    required String teacherId,
    required String studentId,
  }) {
    return ParentChildrenDependencies.getChildDetails(
      teacherId: teacherId,
      studentId: studentId,
    );
  }

  Stream<List<ParentActivity>> activitiesStream({
    required String teacherId,
    required String studentId,
  }) {
    return ParentChildrenDependencies.watchActivities(
      teacherId: teacherId,
      studentId: studentId,
    );
  }
}
