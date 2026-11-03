import 'package:seba/features/parent/domain/entities/child_link.dart';
import 'package:seba/features/parent/domain/entities/parent_activity.dart';
import 'package:seba/features/parent/domain/entities/parent_child_details.dart';
import 'package:seba/features/parent/domain/repositories/parent_children_repository.dart';

class AddChildUseCase {
  const AddChildUseCase(this._repository);

  final ParentChildrenRepository _repository;

  Future<void> call({required String parentUid, required String studentCode}) {
    return _repository.addChild(parentUid: parentUid, studentCode: studentCode);
  }
}

class WatchChildrenUseCase {
  const WatchChildrenUseCase(this._repository);

  final ParentChildrenRepository _repository;

  Stream<List<ChildLink>> call(String parentUid) =>
      _repository.watchChildren(parentUid);
}

class RemoveChildUseCase {
  const RemoveChildUseCase(this._repository);

  final ParentChildrenRepository _repository;

  Future<void> call({
    required String parentUid,
    required String childDocumentId,
  }) {
    return _repository.removeChild(
      parentUid: parentUid,
      childDocumentId: childDocumentId,
    );
  }
}

class GetChildDetailsUseCase {
  const GetChildDetailsUseCase(this._repository);

  final ParentChildrenRepository _repository;

  Future<ParentChildDetails> call({
    required String teacherId,
    required String studentId,
  }) {
    return _repository.getChildDetails(
      teacherId: teacherId,
      studentId: studentId,
    );
  }
}

class WatchParentActivitiesUseCase {
  const WatchParentActivitiesUseCase(this._repository);

  final ParentChildrenRepository _repository;

  Stream<List<ParentActivity>> call({
    required String teacherId,
    required String studentId,
  }) {
    return _repository.watchActivities(
      teacherId: teacherId,
      studentId: studentId,
    );
  }
}
