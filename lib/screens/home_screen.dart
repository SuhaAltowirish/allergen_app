import 'package:flutter/material.dart';
import '../app_state.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets.dart';
import 'allergy_profile_screen.dart';
import 'scan_screen.dart';

// Screen 2: Home. Shows the active allergy profile and the main tools.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final names = appState.allergens
            .map((k) => tr('a_$k'))
            .join(appState.isArabic ? '، ' : ', ');
        return Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                const BrandHeader(),
                ResponsiveBody(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (appState.userName.isNotEmpty) ...[
                          Text(
                            '${tr('hello')} ${appState.userName}',
                            style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0F172A)),
                          ),
                          const SizedBox(height: 14),
                        ],
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0FDF4),
                            borderRadius: BorderRadius.circular(16),
                            border:
                                Border.all(color: const Color(0xFFBBF7D0)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.verified_user_rounded,
                                  color: kTealMid, size: 28),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(tr('activeProfile'),
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: kTealDark)),
                                    const SizedBox(height: 2),
                                    Text(
                                      appState.allergens.isEmpty
                                          ? tr('noAllergens')
                                          : names,
                                      style: const TextStyle(
                                          fontSize: 13, color: kPrimary),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text(tr('tools'),
                            style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0F172A))),
                        const SizedBox(height: 14),
                        _FeatureCard(
                          title: tr('scanBarcode'),
                          subtitle: tr('scanBarcodeSub'),
                          icon: Icons.qr_code_scanner_rounded,
                          color: kTealMid,
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => const ScanScreen())),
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
                                  builder: (_) =>
                                      const ScanScreen(ocrMode: true))),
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
                                  builder: (_) =>
                                      const AllergyProfileScreen())),
                        ),
                        const SizedBox(height: 24),
                        Center(
                          child: Text(tr('disclaimer'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  fontSize: 11, color: Color(0xFF94A3B8))),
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
      color: Colors.white,
      elevation: 1,
      borderRadius: BorderRadius.circular(20),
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
                    Text(title,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(subtitle,
                        style: const TextStyle(
                            fontSize: 12, color: Color(0xFF64748B))),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios_rounded,
                  size: 16, color: Color(0xFF94A3B8)),
            ],
          ),
        ),
      ),
    );
  }
}
