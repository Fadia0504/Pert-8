import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'package:latihan_week8/fcm_token_card.dart';
import 'package:latihan_week8/firebase_options.dart';
import 'package:latihan_week8/notification_service.dart';


Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inisialisasi Firebase.
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Handler pesan background.
  FirebaseMessaging.onBackgroundMessage(
    firebaseMessagingBackgroundHandler,
  );

  runApp(const MyApp());

  // Inisialisasi Notification Service.
  await NotificationService.init();
}


class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Firebase Notification',
      debugShowCheckedModeBanner: false,

      // Navigator global untuk membuka halaman detail notifikasi.
      navigatorKey: navigatorKey,

      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue,
        ),
        useMaterial3: true,
      ),

      home: const AuthWrapper(),
    );
  }
}



class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // Loading status login.
        if (snapshot.connectionState ==
            ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        // Jika login, masuk Dashboard.
        if (snapshot.hasData) {
          return UserInfoScreen(
            user: snapshot.data!,
          );
        }

        // Jika belum login, tampilkan Login.
        return const LoginScreen();
      },
    );
  }
}



class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController =
      TextEditingController();

  final TextEditingController _passwordController =
      TextEditingController();

  bool _isLoading = false;
  String? _errorMessage;

  Future<void> _login() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Login menggunakan Firebase Authentication.
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );


    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage =
            e.message ?? 'Terjadi kesalahan saat login.';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Login Firebase'),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.account_circle,
                size: 100,
                color: Colors.blue,
              ),

              const SizedBox(height: 24),

              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 16),

              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Password',
                  border: OutlineInputBorder(),
                ),
              ),

              const SizedBox(height: 16),

              if (_errorMessage != null)
                Text(
                  _errorMessage!,
                  style: const TextStyle(
                    color: Colors.red,
                  ),
                ),

              const SizedBox(height: 16),

              SizedBox(
                width: double.infinity,
                child: _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(),
                      )
                    : ElevatedButton(
                        onPressed: _login,
                        child: const Text('Login'),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


class UserInfoScreen extends StatefulWidget {
  final User user;

  const UserInfoScreen({
    super.key,
    required this.user,
  });

  @override
  State<UserInfoScreen> createState() =>
      _UserInfoScreenState();
}

class _UserInfoScreenState extends State<UserInfoScreen> {
  bool _isSubscribed = false;

  bool _isTopicLoading = false;

  @override
  void initState() {
    super.initState();

    // Setelah user login dan masuk Dashboard,
    // simpan FCM token ke Firestore.
    _saveUserToken();
  }


  Future<void> _saveUserToken() async {
    try {
      await NotificationService.saveTokenToFirestore();

      debugPrint(
        '[Firestore] Token user berhasil disimpan',
      );
    } catch (e) {
      debugPrint(
        '[Firestore] Gagal menyimpan token: $e',
      );
    }
  }


  Future<void> _subscribe() async {
    setState(() {
      _isTopicLoading = true;
    });

    try {
      await NotificationService.subscribeToTopic();

      if (!mounted) return;

      setState(() {
        _isSubscribed = true;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Berhasil subscribe topic kelas',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Subscribe gagal: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isTopicLoading = false;
        });
      }
    }
  }


  Future<void> _unsubscribe() async {
    setState(() {
      _isTopicLoading = true;
    });

    try {
      await NotificationService.unsubscribeFromTopic();

      if (!mounted) return;

      setState(() {
        _isSubscribed = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Berhasil unsubscribe topic kelas',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unsubscribe gagal: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isTopicLoading = false;
        });
      }
    }
  }

  /// Logout Firebase.
  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard User'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _logout,
            tooltip: 'Logout',
          ),
        ],
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Icon(
              Icons.account_circle,
              size: 100,
              color: Colors.blue,
            ),

            const SizedBox(height: 16),

            const Text(
              'Login Berhasil!',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 16),

            // INFORMASI USER
            Card(
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      'UID: ${widget.user.uid}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      'Email: ${widget.user.email ?? "-"}',
                    ),

                    const SizedBox(height: 8),

                    Text(
                      'Email Terverifikasi: '
                      '${widget.user.emailVerified ? "Ya" : "Tidak"}',
                    ),

                    const SizedBox(height: 8),

                    Text(
                      'Terakhir Login: '
                      '${widget.user.metadata.lastSignInTime}',
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // KARTU FCM TOKEN
            const FcmTokenCard(),

            const SizedBox(height: 24),

            

            const Text(
              'Pengaturan Topic Notifikasi',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 12),

            // Status subscribe perangkat.
            Text(
              _isSubscribed
                  ? 'Status: Subscribe topic kelas'
                  : 'Status: Belum subscribe topic kelas',
            ),

            const SizedBox(height: 12),

            // Tombol subscribe.
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed:
                    (_isTopicLoading || _isSubscribed)
                        ? null
                        : _subscribe,
                icon: const Icon(Icons.notifications_active),
                label: const Text(
                  'Subscribe Topic kelas',
                ),
              ),
            ),

            const SizedBox(height: 8),

            // Tombol unsubscribe.
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed:
                    (_isTopicLoading || !_isSubscribed)
                        ? null
                        : _unsubscribe,
                icon: const Icon(Icons.notifications_off),
                label: const Text(
                  'Unsubscribe Topic kelas',
                ),
              ),
            ),

            if (_isTopicLoading) ...[
              const SizedBox(height: 12),
              const CircularProgressIndicator(),
            ],

            const SizedBox(height: 24),

            
            const Card(
              child: ListTile(
                leading: Icon(
                  Icons.cloud_done,
                  color: Colors.green,
                ),
                title: Text('Firestore Token'),
                subtitle: Text(
                  'Token FCM disimpan pada users/{uid} '
                  'setelah login.',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}