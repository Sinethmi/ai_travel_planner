import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/trip_repository.dart';
import '../models/saved_trip_model.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final AuthService _authService = AuthService();
  final FirestoreService _firestoreService = FirestoreService();

  // Local cache of the profile — shown while the stream reconnects.
  Map<String, dynamic>? _cachedProfile;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProfileOnce();
  }

  // One-shot load so we have something to show immediately before
  // watchUserProfile() emits its first value.
  Future<void> _loadProfileOnce() async {
    try {
      final profile = await _firestoreService.getUserProfile();
      if (mounted) {
        setState(() {
          _cachedProfile = profile;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ── Sign out ───────────────────────────────────────────────────────────────
  Future<void> _handleSignOut() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Sign Out',
                  style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirm != true) return;
    await _authService.signOut();
    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (_) => false,
      );
    }
  }

  // ── Edit name ──────────────────────────────────────────────────────────────
  Future<void> _handleEditName(String currentName) async {
    final controller = TextEditingController(text: currentName);
    final newName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Name'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'Your name'),
          autofocus: true,
          onSubmitted: (v) => Navigator.pop(ctx, v.trim()),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () =>
                  Navigator.pop(ctx, controller.text.trim()),
              child: const Text('Save')),
        ],
      ),
    );
    if (newName == null || newName.isEmpty) return;
    try {
      await _firestoreService.updateUserName(newName);
      await _authService.updateDisplayName(newName);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Name updated!'),
              backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(e.toString()),
              backgroundColor: Colors.red),
        );
      }
    }
  }

  // ── Change password ────────────────────────────────────────────────────────
  Future<void> _handleChangePassword() async {
    final user = _authService.currentUser;
    final isEmailUser =
        user?.providerData.any((p) => p.providerId == 'password') ?? false;

    if (!isEmailUser) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Password change is only available for email/password accounts.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change Password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _PasswordField(controller: currentCtrl, label: 'Current password'),
            const SizedBox(height: 12),
            _PasswordField(controller: newCtrl, label: 'New password'),
            const SizedBox(height: 12),
            _PasswordField(
                controller: confirmCtrl, label: 'Confirm new password'),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              if (newCtrl.text != confirmCtrl.text) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('New passwords do not match.'),
                      backgroundColor: Colors.red),
                );
                return;
              }
              if (newCtrl.text.length < 6) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content:
                          Text('Password must be at least 6 characters.'),
                      backgroundColor: Colors.red),
                );
                return;
              }
              Navigator.pop(ctx);
              try {
                await _authService.changePassword(
                  currentPassword: currentCtrl.text,
                  newPassword: newCtrl.text,
                );
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Password changed successfully!'),
                        backgroundColor: Colors.green),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                        content: Text(e.toString()),
                        backgroundColor: Colors.red),
                  );
                }
              }
            },
            child: const Text('Change'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    // ── Layer 1: Listen to Firebase Auth state changes ────────────────────
    // If the user signs in/out or updates their display name, this rebuilds.
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnapshot) {
        // ── Layer 2: Listen to Firestore profile document in real-time ───
        // This updates trip count, photo URL, custom name, etc. live.
        return StreamBuilder<Map<String, dynamic>?>(
          stream: _firestoreService.watchUserProfile(),
          builder: (context, profileSnapshot) {
            // Prefer Firestore data; fall back to auth user; then local cache.
            final profile =
                profileSnapshot.data ?? _cachedProfile ?? {};

            final authUser = authSnapshot.data ??
                FirebaseAuth.instance.currentUser;

            // Resolve display name: Firestore > Auth > fallback
            final name = (profile['name'] as String?)?.isNotEmpty == true
                ? profile['name'] as String
                : authUser?.displayName?.isNotEmpty == true
                    ? authUser!.displayName!
                    : 'Traveller';

            // Resolve email: Firestore > Auth > empty
            final email = (profile['email'] as String?)?.isNotEmpty == true
                ? profile['email'] as String
                : authUser?.email ?? '';

            // Resolve photo URL: Firestore > Auth photo > empty
            final photoUrl =
                (profile['photoUrl'] as String?)?.isNotEmpty == true
                    ? profile['photoUrl'] as String
                    : authUser?.photoURL ?? '';

            return _buildBody(
              name: name,
              email: email,
              photoUrl: photoUrl,
              profile: profile,
            );
          },
        );
      },
    );
  }

  Widget _buildBody({
    required String name,
    required String email,
    required String photoUrl,
    required Map<String, dynamic> profile,
  }) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // ── App bar with avatar ──────────────────────────────────────
          SliverAppBar(
            expandedHeight: 240,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF1565C0),
                      Color(0xFF1976D2),
                      Color(0xFF42A5F5),
                    ],
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(height: 40),
                    // Avatar — tapping opens the edit-name dialog.
                    GestureDetector(
                      onTap: () => _handleEditName(name),
                      child: Stack(
                        children: [
                          CircleAvatar(
                            radius: 50,
                            backgroundColor: Colors.white24,
                            backgroundImage: photoUrl.isNotEmpty
                                ? NetworkImage(photoUrl)
                                : null,
                            child: photoUrl.isEmpty
                                ? Text(
                                    name.isNotEmpty
                                        ? name[0].toUpperCase()
                                        : '?',
                                    style: const TextStyle(
                                        fontSize: 36,
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold),
                                  )
                                : null,
                          ),
                          Positioned(
                            bottom: 0,
                            right: 0,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.edit,
                                  size: 14, color: Color(0xFF1976D2)),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(name,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(email,
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 14)),
                  ],
                ),
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Stats row: live trip count from TripRepository ──
                  StreamBuilder<List<SavedTrip>>(
                    stream: TripRepository.instance.watchTrips(),
                    builder: (context, tripSnapshot) {
                      final tripCount =
                          tripSnapshot.data?.length ?? profile['tripCount'] ?? 0;

                      // Count unique destinations across all trips.
                      final placesCount = tripSnapshot.hasData
                          ? tripSnapshot.data!
                              .expand((t) => t.destinations)
                              .toSet()
                              .length
                          : profile['placesCount'] ?? 0;

                      return Row(
                        children: [
                          _StatCard(
                              icon: Icons.flight_takeoff,
                              value: '$tripCount',
                              label: 'Trips'),
                          const SizedBox(width: 12),
                          _StatCard(
                              icon: Icons.place,
                              value: '$placesCount',
                              label: 'Places'),
                          const SizedBox(width: 12),
                          _StatCard(
                              icon: Icons.star,
                              value: '4.9',
                              label: 'Rating'),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 24),

                  // ── Account section ──────────────────────────────────
                  _SectionHeader(title: 'Account'),
                  _SettingsTile(
                    icon: Icons.person_outline,
                    title: 'Edit Name',
                    subtitle: name,
                    onTap: () => _handleEditName(name),
                  ),
                  _SettingsTile(
                    icon: Icons.lock_outline,
                    title: 'Change Password',
                    subtitle: 'Update your password',
                    onTap: _handleChangePassword,
                  ),
                  _SettingsTile(
                    icon: Icons.email_outlined,
                    title: 'Email Address',
                    subtitle: email,
                    onTap: null, // read-only
                  ),

                  const SizedBox(height: 16),

                  // ── App section ──────────────────────────────────────
                  _SectionHeader(title: 'App'),
                  _DarkModeTile(),
                  _SettingsTile(
                    icon: Icons.notifications_outlined,
                    title: 'Notifications',
                    subtitle: 'Manage trip reminders',
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content:
                                Text('Notification settings coming soon!')),
                      );
                    },
                  ),
                  _SettingsTile(
                    icon: Icons.info_outline,
                    title: 'About',
                    subtitle: 'Metro Itinerary Planner v1.0',
                    onTap: () => showAboutDialog(
                      context: context,
                      applicationName: 'Metro Itinerary Planner',
                      applicationVersion: '1.0.0',
                    ),
                  ),

                  const SizedBox(height: 24),

                  // ── Sign out ─────────────────────────────────────────
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _handleSignOut,
                      icon: const Icon(Icons.logout, color: Colors.red),
                      label: const Text('Sign Out',
                          style: TextStyle(color: Colors.red)),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.red),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Helper widgets ─────────────────────────────────────────────────────────────

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  const _StatCard(
      {required this.icon, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark
              ? Colors.grey[850]
              : Colors.grey[100],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.withOpacity(0.15)),
        ),
        child: Column(
          children: [
            Icon(icon, color: const Color(0xFF1976D2), size: 24),
            const SizedBox(height: 6),
            Text(value,
                style: const TextStyle(
                    fontSize: 20, fontWeight: FontWeight.bold)),
            Text(label,
                style:
                    TextStyle(fontSize: 12, color: Colors.grey[600])),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(title,
          style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.grey[500],
              letterSpacing: 0.8)),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  const _SettingsTile(
      {required this.icon,
      required this.title,
      required this.subtitle,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: const Color(0xFF1976D2).withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: const Color(0xFF1976D2), size: 20),
      ),
      title: Text(title,
          style: const TextStyle(fontWeight: FontWeight.w500)),
      subtitle: Text(subtitle,
          style: TextStyle(fontSize: 12, color: Colors.grey[500]),
          maxLines: 1,
          overflow: TextOverflow.ellipsis),
      trailing: onTap != null
          ? const Icon(Icons.chevron_right, color: Colors.grey)
          : null,
      onTap: onTap,
    );
  }
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();

  static _MyAppState? of(BuildContext context) =>
      context.findAncestorStateOfType<_MyAppState>();
}

class _MyAppState extends State<MyApp> {
  bool isDarkMode = false;

  void toggleTheme(bool value) {
    setState(() {
      isDarkMode = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Metro Itinerary Planner',
      theme: ThemeData(
        brightness: Brightness.light,
        primaryColor: const Color.fromARGB(255, 46, 130, 233),
        scaffoldBackgroundColor: Colors.white,
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        primaryColor: const Color.fromARGB(255, 46, 130, 233),
        scaffoldBackgroundColor: Colors.black,
      ),
    );
  }
}

class _DarkModeTile extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final appState = MyApp.of(context);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: const Color(0xFF1976D2).withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Icon(Icons.dark_mode_outlined,
            color: Color(0xFF1976D2), size: 20),
      ),
      title: const Text('Dark Mode',
          style: TextStyle(fontWeight: FontWeight.w500)),
      subtitle: Text('Switch app appearance',
          style: TextStyle(fontSize: 12, color: Colors.grey[500])),
      trailing: Switch(
        value: appState?.isDarkMode ?? false,
        onChanged: (v) => appState?.toggleTheme(v),
        activeThumbColor: const Color(0xFF1976D2),
      ),
    );
  }
}

class _PasswordField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  const _PasswordField({required this.controller, required this.label});

  @override
  State<_PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<_PasswordField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: widget.controller,
      obscureText: _obscure,
      decoration: InputDecoration(
        labelText: widget.label,
        border: const OutlineInputBorder(),
        suffixIcon: IconButton(
          icon: Icon(_obscure ? Icons.visibility_off : Icons.visibility),
          onPressed: () => setState(() => _obscure = !_obscure),
        ),
      ),
    );
  }
}