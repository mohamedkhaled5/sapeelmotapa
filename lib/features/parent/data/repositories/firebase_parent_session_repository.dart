import 'package:firebase_auth/firebase_auth.dart';
import 'package:seba/features/parent/domain/entities/parent_session.dart';
import 'package:seba/features/parent/domain/repositories/parent_session_repository.dart';

class FirebaseParentSessionRepository implements ParentSessionRepository {
  FirebaseParentSessionRepository({FirebaseAuth? auth})
    : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  @override
  ParentSession? get currentSession {
    final user = _auth.currentUser;
    if (user == null) return null;

    return ParentSession(
      uid: user.uid,
      email: user.email ?? '',
      displayName: user.displayName,
    );
  }

  @override
  Future<void> signOut() => _auth.signOut();
}
