import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../app_state.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets.dart';
import 'home_screen.dart';

// Screen 1: Login / Register.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();

  bool _isRegister = false;
  bool _hidePass = true;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  // Friendly message instead of the raw Firebase error.
  String _authError(Object e) {
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'invalid-credential':
        case 'user-not-found':
        case 'wrong-password':
        case 'invalid-email':
          return tr('errCred');
        case 'email-already-in-use':
          return tr('errExists');
        case 'weak-password':
          return tr('errWeak');
        case 'network-request-failed':
          return tr('errNet');
      }
    }
    return tr('errGeneric');
  }

  // INTEGRATION (Ghala): replace with Firebase Auth (sign in / sign up).
  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;

    setState(() => _busy = true);

    try {
      if (_isRegister) {
        UserCredential userCredential = await FirebaseAuth.instance
            .createUserWithEmailAndPassword(
              email: _email.text.trim(),
              password: _pass.text.trim(),
            );

        // هنا تم توحيد الاسم إلى allergens (بالجمع)
        await FirebaseFirestore.instance
            .collection('users')
            .doc(userCredential.user!.uid)
            .set({
              'name': _name.text.trim(),
              'email': _email.text.trim(),
              'allergens': [],
            });

        appState.setUser(_name.text.trim());
        appState.setAllergens({});
      } else {
        UserCredential userCredential = await FirebaseAuth.instance
            .signInWithEmailAndPassword(
              email: _email.text.trim(),
              password: _pass.text.trim(),
            );

        DocumentSnapshot userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(userCredential.user!.uid)
            .get();

        String userName = userDoc.exists
            ? (userDoc['name'] ?? 'مستخدم')
            : _email.text.split('@').first;
        appState.setUser(userName);

        // --- جلب الحساسيات من حقل allergens الأساسي فقط ---
        if (userDoc.exists && userDoc.data() != null) {
          final data = userDoc.data() as Map<String, dynamic>;
          if (data.containsKey('allergens') && data['allergens'] != null) {
            List<dynamic> savedAllergens = data['allergens'];
            appState.setAllergens(Set<String>.from(savedAllergens));
          } else {
            appState.setAllergens({});
          }
        }
        // ----------------------------------------------------
      }

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomeScreen()),
      );
    } catch (e) {
      debugPrint('LOGIN ERROR: $e');

      if (!mounted) return;
      setState(() => _busy = false);

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(_authError(e))));
    }
  }

  String? _req(String? v) =>
      (v == null || v.trim().isEmpty) ? tr('required') : null;

  @override
  Widget build(BuildContext context) {
    return AppStateBuilder(builder: _buildScreen);
  }

  Widget _buildScreen(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;
    final bottomPad = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: context.isDark
                      ? const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xFF0F3D39), kDarkBg],
                          stops: [0.0, 0.45],
                        )
                      : const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xFFE6F4F1), kBg],
                          stops: [0.0, 0.42],
                        ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      children: [
                        Container(
                          width: double.infinity,
                          clipBehavior: Clip.antiAlias,
                          padding: EdgeInsets.fromLTRB(16, topPad + 8, 16, 24),
                          decoration: const BoxDecoration(
                            gradient: kHeaderGradient,
                            borderRadius: BorderRadius.vertical(
                              bottom: Radius.circular(28),
                            ),
                          ),
                          child: Column(
                            children: [
                              const Align(
                                alignment: AlignmentDirectional.centerEnd,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [ThemeButton(), LangButton()],
                                ),
                              ),
                              const SizedBox(height: 2),
                              const AppLogo(size: 76),
                              const SizedBox(height: 10),
                              const Text(
                                'AllergenApp',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 25,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.0,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                tr('tagline'),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.88),
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 600),
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: context.cardBg,
                                  borderRadius: BorderRadius.circular(22),
                                  border: Border.all(
                                    color: context.borderCol,
                                    width: 1,
                                  ),
                                  boxShadow: context.isDark
                                      ? const []
                                      : [
                                          BoxShadow(
                                            color: Colors.black.withValues(alpha: 0.04),
                                            blurRadius: 16,
                                            offset: const Offset(0, 6),
                                          ),
                                        ],
                                ),
                                child: Form(
                                  key: _formKey,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _isRegister ? tr('register') : tr('login'),
                                        style: TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.bold,
                                          color: context.isDark
                                              ? kTealLight
                                              : kTealDark,
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                      if (_isRegister) ...[
                                        TextFormField(
                                          controller: _name,
                                          validator: _req,
                                          decoration: _dec(
                                            context,
                                            tr('name'),
                                            Icons.person_outline,
                                          ),
                                        ),
                                        const SizedBox(height: 14),
                                      ],
                                      TextFormField(
                                        controller: _email,
                                        keyboardType: TextInputType.emailAddress,
                                        validator: (v) {
                                          if (_req(v) != null) return tr('required');
                                          return v!.contains('@') && v.contains('.')
                                              ? null
                                              : tr('badEmail');
                                        },
                                        decoration: _dec(
                                          context,
                                          tr('email'),
                                          Icons.email_outlined,
                                        ),
                                      ),
                                      const SizedBox(height: 14),
                                      TextFormField(
                                        controller: _pass,
                                        obscureText: _hidePass,
                                        validator: (v) {
                                          if (_req(v) != null) return tr('required');
                                          return v!.length >= 6
                                              ? null
                                              : tr('shortPass');
                                        },
                                        decoration: _dec(
                                          context,
                                          tr('password'),
                                          Icons.lock_outline,
                                        ).copyWith(
                                          suffixIcon: IconButton(
                                            icon: Icon(
                                              _hidePass
                                                  ? Icons.visibility_off
                                                  : Icons.visibility,
                                            ),
                                            onPressed: () => setState(
                                              () => _hidePass = !_hidePass,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 22),
                                      SizedBox(
                                        width: double.infinity,
                                        height: 52,
                                        child: FilledButton(
                                          style: FilledButton.styleFrom(
                                            backgroundColor: kPrimary,
                                            foregroundColor: Colors.white,
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(16),
                                            ),
                                          ),
                                          onPressed: _busy ? null : _submit,
                                          child: _busy
                                              ? const SizedBox(
                                                  width: 22,
                                                  height: 22,
                                                  child: CircularProgressIndicator(
                                                    strokeWidth: 2.5,
                                                    color: Colors.white,
                                                  ),
                                                )
                                              : Text(
                                                  _isRegister
                                                      ? tr('register')
                                                      : tr('login'),
                                                  style: const TextStyle(
                                                    fontSize: 16,
                                                  ),
                                                ),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Center(
                                        child: TextButton(
                                          onPressed: () => setState(
                                            () => _isRegister = !_isRegister,
                                          ),
                                          child: Text(
                                            _isRegister
                                                ? tr('haveAcc')
                                                : tr('noAcc'),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: bottomPad + 12),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  InputDecoration _dec(BuildContext context, String label, IconData icon) =>
      InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: context.isDark ? kDarkBg : kBg,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      );
}