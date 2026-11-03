import 'package:seba/features/parent/domain/entities/child_link.dart';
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
