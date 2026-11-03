import 'package:seba/features/parent/data/repositories/firebase_parent_children_repository.dart';
import 'package:seba/features/parent/domain/usecases/parent_children_use_cases.dart';

class ParentChildrenDependencies {
  ParentChildrenDependencies._();

  static final _repository = FirebaseParentChildrenRepository();
  static final addChild = AddChildUseCase(_repository);
  static final watchChildren = WatchChildrenUseCase(_repository);
  static final removeChild = RemoveChildUseCase(_repository);
  static final getChildDetails = GetChildDetailsUseCase(_repository);
  static final watchActivities = WatchParentActivitiesUseCase(_repository);
}
