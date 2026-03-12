import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Stream<User?> authStateChanges() => _auth.authStateChanges();

  Future<UserCredential> registrar({
    required String email,
    required String senha,
  }) async {
    return _auth.createUserWithEmailAndPassword(email: email, password: senha);
  }

  Future<UserCredential> login({
    required String email,
    required String senha,
  }) async {
    return _auth.signInWithEmailAndPassword(email: email, password: senha);
  }

  Future<void> logout() async {
    await _auth.signOut();
  }
}
