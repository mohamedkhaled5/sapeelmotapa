import 'package:seba/features/parent/domain/entities/child_link.dart';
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
}
