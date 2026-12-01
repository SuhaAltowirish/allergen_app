import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../app_state.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets.dart';
import 'allergy_profile_screen.dart';
import 'auth_screen.dart';
import 'scan_screen.dart';

// Screen 2: Home. Shows the active allergy profile and the main tools.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  // Signs out and returns to the login screen.
  Future<void> _logout(BuildContext context) async {
    final nav = Navigator.of(context);
    await FirebaseAuth.instance.signOut();
    appState.setUser('');
    appState.setAllergens({});
    nav.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const AuthScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final names =
            appState.allergens.map((k) => tr('a_$k')).join(tr('sep'));
        final topPad = MediaQuery.of(context).padding.top;

        return Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  clipBehavior: Clip.antiAlias,
                  padding: EdgeInsets.fromLTRB(16, topPad + 10, 16, 20),
                  decoration: const BoxDecoration(
                    gradient: kHeaderGradient,
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(24),
                    ),
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 600),
                      child: Row(
                        children: [
                          const AppLogo(size: 46),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'AllergenApp',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 19,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  appState.userName.isNotEmpty
                                      ? trWelcome(appState.userName)
                                      : tr('tagline'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.86),
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const ThemeButton(),
                          const LangButton(),
                        ],
                      ),
                    ),
                  ),
                ),
                ResponsiveBody(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: context.isDark
                                ? const Color(0xFF123A35)
                                : const Color(0xFFF0FDF4),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: context.isDark
                                  ? const Color(0xFF1F5B52)
                                  : const Color(0xFFBBF7D0),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.verified_user_rounded,
                                color: kTealMid,
                                size: 28,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      tr('activeProfile'),
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: context.isDark
                                            ? kTealLight
                                            : kTealDark,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      appState.allergens.isEmpty
                                          ? tr('noAllergens')
                                          : names,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: context.accent,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          tr('tools'),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 14),
                        _FeatureCard(
                          title: tr('scanBarcode'),
                          subtitle: tr('scanBarcodeSub'),
                          icon: Icons.qr_code_scanner_rounded,
                          color: kTealMid,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ScanScreen(),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        _FeatureCard(
                          title: tr('scanLabel'),
                          subtitle: tr('scanLabelSub'),
                          icon: Icons.document_scanner_rounded,
                          color: const Color(0xFF2563EB),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ScanScreen(ocrMode: true),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        _FeatureCard(
                          title: tr('myAllergies'),
                          subtitle: tr('myAllergiesSub'),
                          icon: Icons.health_and_safety_rounded,
                          color: kAmber,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const AllergyProfileScreen(),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Center(
                          child: TextButton.icon(
                            onPressed: () => _logout(context),
                            icon: const Icon(Icons.logout_rounded, size: 18),
                            label: Text(tr('logout')),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Center(
                          child: Text(
                            tr('disclaimer'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// Card used for the main tools on the home screen.
class _FeatureCard extends StatelessWidget {
  final String title, subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _FeatureCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.cardBg,
      elevation: context.isDark ? 0 : 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: context.isDark
            ? const BorderSide(color: kDarkBorder)
            : BorderSide.none,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [color, Color.lerp(color, Colors.white, 0.25)!],
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: Colors.white, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 12, color: context.textSub),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 16,
                color: Color(0xFF94A3B8),
              ),
            ],
          ),
        ),
      ),
    );
  }
}