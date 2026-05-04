import 'package:firebase_core/firebase_core.dart';
import 'package:apex_core/firebase_options.dart';

class FirebaseBootstrapResult {
  const FirebaseBootstrapResult.ready()
      : ready = true,
        message = null;

  const FirebaseBootstrapResult.notConfigured(this.message) : ready = false;

  final bool ready;
  final String? message;
}

class FirebaseBootstrap {
  static Future<FirebaseBootstrapResult> initialize() async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      }
      return const FirebaseBootstrapResult.ready();
    } on UnsupportedError catch (error) {
      return FirebaseBootstrapResult.notConfigured(error.message);
    } on FirebaseException catch (error) {
      return FirebaseBootstrapResult.notConfigured(
        error.message ?? 'Firebase initialization failed: ${error.code}',
      );
    }
  }
}
