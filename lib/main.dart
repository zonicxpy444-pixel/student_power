import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'feed_tab.dart';
import 'reels_tab.dart';
import 'tasks_leaderboard_tab.dart';
import 'chats_tab.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const StudentPowerApp());
}

class StudentPowerApp extends StatelessWidget {
  const StudentPowerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Student Power',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0A0A12),
        colorScheme: const ColorScheme.dark(
          primary: Colors.deepPurpleAccent,
          secondary: Colors.pinkAccent,
          surface: Color(0xFF141422),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF0A0A12),
          elevation: 0,
        ),
      ),
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          if (snapshot.hasData) {
            return const MainNavigationScreen();
          }
          return const AuthScreen();
        },
      ),
    );
  }
}

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _referralController = TextEditingController();
  bool isLogin = true;
  bool loading = false;

  String _generateReferralCode(String uid) {
    return 'SP${uid.substring(0, 5).toUpperCase()}';
  }

  Future<void> _submit() async {
    setState(() => loading = true);
    try {
      if (isLogin) {
        final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        );
        await _ensureUserDoc(cred.user!);
      } else {
        final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        );
        final uid = cred.user!.uid;
        final name = _nameController.text.trim().isEmpty
            ? _emailController.text.trim().split('@')[0]
            : _nameController.text.trim();
        final myCode = _generateReferralCode(uid);
        final enteredRefCode = _referralController.text.trim().toUpperCase();

        int startingPoints = 0;

        if (enteredRefCode.isNotEmpty) {
          final refQuery = await FirebaseFirestore.instance
              .collection('users')
              .where('referralCode', isEqualTo: enteredRefCode)
              .limit(1)
              .get();

          if (refQuery.docs.isNotEmpty) {
            final referrerDoc = refQuery.docs.first;
            await referrerDoc.reference.update({
              'points': FieldValue.increment(70),
              'referralsCount': FieldValue.increment(1),
            });
            startingPoints = 20;
          }
        }

        await FirebaseFirestore.instance.collection('users').doc(uid).set({
          'uid': uid,
          'name': name,
          'email': _emailController.text.trim(),
          'points': startingPoints,
          'referralCode': myCode,
          'referralsCount': 0,
          'postsCount': 0,
          'likesGiven': 0,
          'claimedTasks': [],
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message ?? 'Authentication Error')),
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _ensureUserDoc(User user) async {
    final docRef = FirebaseFirestore.instance.collection('users').doc(user.uid);
    final doc = await docRef.get();
    if (!doc.exists) {
      await docRef.set({
        'uid': user.uid,
        'name': user.email?.split('@')[0] ?? 'Member',
        'email': user.email ?? '',
        'points': 0,
        'referralCode': _generateReferralCode(user.uid),
        'referralsCount': 0,
        'postsCount': 0,
        'likesGiven': 0,
        'claimedTasks': [],
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(colors: [Colors.deepPurpleAccent, Colors.pinkAccent]),
                ),
                child: const Icon(Icons.bolt, size: 52, color: Colors.white),
              ),
              const SizedBox(height: 16),
              const Text(
                'STUDENT POWER',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, letterSpacing: 1.5),
              ),
              const SizedBox(height: 6),
              Text(
                isLogin ? 'Welcome back' : 'Join & Earn Rewards',
                style: const TextStyle(color: Colors.white54),
              ),
              const SizedBox(height: 24),
              if (!isLogin) ...[
                TextField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    labelText: 'Your Name',
                    filled: true,
                    fillColor: Colors.white.withOpacity(0.05),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              TextField(
                controller: _emailController,
                decoration: InputDecoration(
                  labelText: 'Email',
                  filled: true,
                  fillColor: Colors.white.withOpacity(0.05),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Password (min 6 chars)',
                  filled: true,
                  fillColor: Colors.white.withOpacity(0.05),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                ),
              ),
              if (!isLogin) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: _referralController,
                  decoration: InputDecoration(
                    labelText: 'Referral Code (Optional)',
                    filled: true,
                    fillColor: Colors.white.withOpacity(0.05),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                  ),
                ),
              ],
              const SizedBox(height: 22),
              loading
                  ? const CircularProgressIndicator()
                  : ElevatedButton(
                      onPressed: _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepPurpleAccent,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(50),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: Text(isLogin ? 'Login' : 'Create Account', style: const TextStyle(fontSize: 16)),
                    ),
              TextButton(
                onPressed: () => setState(() => isLogin = !isLogin),
                child: Text(isLogin ? 'New here? Create Account' : 'Already have an account? Login'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = const [
    FeedTab(),
    ReelsTab(),
    TasksTab(),
    LeaderboardTab(),
    ChatsListTab(),
  ];

  final List<String> _titles = const [
    'Student Power',
    'Reels',
    'Missions',
    'Leaderboard',
    'Chats',
  ];

  @override
  void initState() {
    super.initState();
    _syncCurrentUser();
  }

  Future<void> _syncCurrentUser() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final docRef = FirebaseFirestore.instance.collection('users').doc(user.uid);
    final doc = await docRef.get();
    if (!doc.exists) {
      await docRef.set({
        'uid': user.uid,
        'name': user.email?.split('@')[0] ?? 'Member',
        'email': user.email ?? '',
        'points': 0,
        'referralCode': 'SP${user.uid.substring(0, 5).toUpperCase()}',
        'referralsCount': 0,
        'postsCount': 0,
        'likesGiven': 0,
        'claimedTasks': [],
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_currentIndex], style: const TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.4)),
        actions: [
          StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance.collection('users').doc(uid).snapshots(),
            builder: (context, snapshot) {
              final pts = (snapshot.data?.data() as Map<String, dynamic>?)?['points'] ?? 0;
              return Container(
                margin: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Colors.amber, Colors.orangeAccent]),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.stars, size: 16, color: Colors.black87),
                    const SizedBox(width: 4),
                    Text('$pts', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black87)),
                  ],
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout, size: 21),
            onPressed: () => FirebaseAuth.instance.signOut(),
          ),
        ],
      ),
      body: _screens[_currentIndex],
      bottomNavigationBar: NavigationBar(
        height: 64,
        backgroundColor: const Color(0xFF0E0E18),
        indicatorColor: Colors.deepPurpleAccent.withOpacity(0.25),
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_filled), label: 'Feed'),
          NavigationDestination(icon: Icon(Icons.slow_motion_video), label: 'Reels'),
          NavigationDestination(icon: Icon(Icons.military_tech_outlined), selectedIcon: Icon(Icons.military_tech), label: 'Tasks'),
          NavigationDestination(icon: Icon(Icons.emoji_events_outlined), selectedIcon: Icon(Icons.emoji_events), label: 'Rank'),
          NavigationDestination(icon: Icon(Icons.chat_bubble_outline), selectedIcon: Icon(Icons.chat_bubble), label: 'Chats'),
        ],
      ),
    );
  }
}
