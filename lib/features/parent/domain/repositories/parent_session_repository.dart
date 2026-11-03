import 'package:seba/features/parent/domain/entities/parent_session.dart';

abstract interface class ParentSessionRepository {
  ParentSession? get currentSession;

  Future<void> signOut();
}
