import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:apex_core/src/app_services.dart';
import 'package:apex_core/src/services/auth_service.dart';
import 'package:apex_core/src/ui/admin_asset_form_screen.dart';
import 'package:apex_core/src/ui/common.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.services});

  final AppServices services;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          if (!services.firebaseReady)
            _SetupCard(message: services.setupMessage)
          else
            const _FirebaseReadyCard(),
          const SizedBox(height: 16),
          StreamBuilder<User?>(
            stream: services.auth.authStateChanges(),
            initialData: services.auth.currentUser,
            builder: (context, snapshot) {
              final user = snapshot.data;
              return _AuthCard(services: services, user: user);
            },
          ),
          const SizedBox(height: 16),
          const _MediaHostingCard(),
        ],
      ),
    );
  }
}

class _SetupCard extends StatelessWidget {
  const _SetupCard({required this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const ApexPill(
              label: 'Firebase pending',
              icon: Icons.settings_outlined,
            ),
            const SizedBox(height: 14),
            Text(
              'Firebase is prepared, not activated',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              message ?? 'Run flutterfire configure with your Spark project.',
              style: const TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 12),
            const Text(
              'Needed: project ID, Anonymous + Google Auth, Firestore region, Android/iOS app IDs, SHA fingerprints, iOS URL scheme, and an admin UID.',
            ),
          ],
        ),
      ),
    );
  }
}

class _FirebaseReadyCard extends StatelessWidget {
  const _FirebaseReadyCard();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: ListTile(
        leading: Icon(Icons.verified_user_outlined),
        title: Text('Firebase ready'),
        subtitle: Text('Auth, Firestore and Analytics are available.'),
      ),
    );
  }
}

class _AuthCard extends StatefulWidget {
  const _AuthCard({required this.services, required this.user});

  final AppServices services;
  final User? user;

  @override
  State<_AuthCard> createState() => _AuthCardState();
}

class _AuthCardState extends State<_AuthCard> {
  bool _busy = false;

  Future<void> _googleSignIn() async {
    setState(() => _busy = true);
    try {
      await widget.services.auth.signInWithGoogle();
    } on SignInCancelledException {
      // User cancelled the provider sheet; no error UI needed.
    } on FirebaseAuthException catch (error) {
      _show(error.message ?? error.code);
    } on StateError catch (error) {
      _show(error.message);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _signOut() async {
    setState(() => _busy = true);
    try {
      await widget.services.auth.signOutToGuest();
    } on FirebaseAuthException catch (error) {
      _show(error.message ?? error.code);
    } on StateError catch (error) {
      _show(error.message);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  void _show(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final firebaseReady = widget.services.firebaseReady;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Account',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 12),
            SelectableText(
              user == null
                  ? 'No Firebase user yet.'
                  : 'UID: ${user.uid}\nMode: ${user.isAnonymous ? 'Guest' : 'Google'}\nEmail: ${user.email ?? '-'}',
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                FilledButton.icon(
                  onPressed: firebaseReady && !_busy ? _googleSignIn : null,
                  icon: const Icon(Icons.login),
                  label: Text(user?.isAnonymous == false
                      ? 'Switch Google account'
                      : 'Continue with Google'),
                ),
                OutlinedButton.icon(
                  onPressed: firebaseReady && !_busy ? _signOut : null,
                  icon: const Icon(Icons.logout),
                  label: const Text('Back to guest'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _AdminEntry(services: widget.services),
          ],
        ),
      ),
    );
  }
}

class _AdminEntry extends StatelessWidget {
  const _AdminEntry({required this.services});

  final AppServices services;

  @override
  Widget build(BuildContext context) {
    if (!services.firebaseReady) {
      return const Text(
        'Admin metadata entry becomes available after Firebase is configured.',
        style: TextStyle(color: Colors.white70),
      );
    }

    return FutureBuilder<bool>(
      future: services.adminAssets.isCurrentUserAdmin(),
      builder: (context, snapshot) {
        final isAdmin = snapshot.data == true;
        final userId = services.auth.currentUser?.uid ?? '<uid>';

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isAdmin)
              Text(
                'To unlock admin, create config/admins/uids/$userId in Firestore.',
                style: const TextStyle(color: Colors.white70),
              ),
            const SizedBox(height: 10),
            FilledButton.tonalIcon(
              onPressed: isAdmin
                  ? () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => AdminAssetFormScreen(
                            services: services,
                          ),
                        ),
                      );
                    }
                  : null,
              icon: const Icon(Icons.admin_panel_settings_outlined),
              label: const Text('Open admin asset form'),
            ),
          ],
        );
      },
    );
  }
}

class _MediaHostingCard extends StatelessWidget {
  const _MediaHostingCard();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const ApexPill(
              label: 'Spark-safe media',
              icon: Icons.cloud_queue_outlined,
            ),
            const SizedBox(height: 14),
            Text(
              'Where to put test media',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Use any HTTPS host with public read access and CORS for web, for example Synology/Nginx later, a CDN, or another static host. Then paste those URLs into the admin form. Do not use Firebase Storage for the MVP.',
            ),
          ],
        ),
      ),
    );
  }
}
