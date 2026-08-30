import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  Stream<User?> get userStream => _auth.authStateChanges();
  User? get currentUser => _auth.currentUser;

  // Fungsi helper untuk inisialisasi profile user di Firestore
  Future<void> _ensureUserProfileExists(User user) async {
    final userRef = _db.collection('users').doc(user.uid);
    final doc = await userRef.get();

    // Hanya buat dokumen baru jika user belum pernah terdaftar di Firestore
    if (!doc.exists) {
      await userRef.set({
        'uid': user.uid,
        'email': user.email,
        'name': user.displayName ?? emailToName(user.email),
        'dailyCalorieTarget': 2000,
        'proteinTarget': 150,
        'carbsTarget': 200,
        'fatTarget': 60,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  String emailToName(String? email) {
    if (email == null) return "User";
    return email.split('@').first;
  }

  // Sign In Email & Password
  Future<UserCredential?> signInWithEmail(String email, String password, {required bool isLogin}) async {
    UserCredential credential;
    if (isLogin) {
      credential = await _auth.signInWithEmailAndPassword(email: email, password: password);
    } else {
      credential = await _auth.createUserWithEmailAndPassword(email: email, password: password);
    }

    if (credential.user != null) {
      await _ensureUserProfileExists(credential.user!);
    }
    return credential;
  }

  // Sign In Google
  Future<UserCredential?> signInWithGoogle() async {
    final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
    if (googleUser == null) return null;

    final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
    final AuthCredential credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    final UserCredential userCredential = await _auth.signInWithCredential(credential);
    
    if (userCredential.user != null) {
      await _ensureUserProfileExists(userCredential.user!);
    }
    return userCredential;
  }

  Future<void> signOut() async {
    await _googleSignIn.signOut();
    await _auth.signOut();
  }
}