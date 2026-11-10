import 'package:flutter/material.dart';

import '../app_state.dart';

import '../strings.dart';

import '../theme.dart';

import '../widgets.dart';

import 'home_screen.dart';

import 'package:firebase_auth/firebase_auth.dart';

import 'package:cloud_firestore/cloud_firestore.dart';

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

  @override
  void dispose() {
    _name.dispose();

    _email.dispose();

    _pass.dispose();

    super.dispose();
  }

  // INTEGRATION (Ghala): replace with Firebase Auth (sign in / sign up).

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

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

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomeScreen()),
      );
    } catch (e) {
      print('LOGIN ERROR: $e');

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('خطأ: $e')));
    }
  }

  String? _req(String? v) =>
      (v == null || v.trim().isEmpty) ? tr('required') : null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            const BrandHeader(),

            ResponsiveBody(
              child: Padding(
                padding: const EdgeInsets.all(24),

                child: Form(
                  key: _formKey,

                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,

                    children: [
                      Text(
                        _isRegister ? tr('register') : tr('login'),

                        style: const TextStyle(
                          fontSize: 20,

                          fontWeight: FontWeight.bold,

                          color: kTealDark,
                        ),
                      ),

                      const SizedBox(height: 16),

                      if (_isRegister) ...[
                        TextFormField(
                          controller: _name,

                          validator: _req,

                          decoration: _dec(tr('name'), Icons.person_outline),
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

                        decoration: _dec(tr('email'), Icons.email_outlined),
                      ),

                      const SizedBox(height: 14),

                      TextFormField(
                        controller: _pass,

                        obscureText: _hidePass,

                        validator: (v) {
                          if (_req(v) != null) return tr('required');

                          return v!.length >= 6 ? null : tr('shortPass');
                        },

                        decoration: _dec(tr('password'), Icons.lock_outline)
                            .copyWith(
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _hidePass
                                      ? Icons.visibility_off
                                      : Icons.visibility,
                                ),

                                onPressed: () =>
                                    setState(() => _hidePass = !_hidePass),
                              ),
                            ),
                      ),

                      const SizedBox(height: 24),

                      SizedBox(
                        width: double.infinity,

                        height: 52,

                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: kPrimary,

                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),

                          onPressed: _submit,

                          child: Text(
                            _isRegister ? tr('register') : tr('login'),

                            style: const TextStyle(fontSize: 16),
                          ),
                        ),
                      ),

                      Center(
                        child: TextButton(
                          onPressed: () =>
                              setState(() => _isRegister = !_isRegister),

                          child: Text(
                            _isRegister ? tr('haveAcc') : tr('noAcc'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _dec(String label, IconData icon) => InputDecoration(
    labelText: label,

    prefixIcon: Icon(icon),

    filled: true,

    fillColor: Colors.white,

    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
  );
}
