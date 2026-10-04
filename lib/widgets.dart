import 'package:flutter/material.dart';
import 'app_state.dart';
import 'strings.dart';
import 'theme.dart';

// Limits the content width so the layout looks good on tablets and wide screens.
class ResponsiveBody extends StatelessWidget {
  final Widget child;
  const ResponsiveBody({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: child,
      ),
    );
  }
}

// App icon drawn in code, so it can be used at any size.
class AppLogo extends StatelessWidget {
  final double size;
  const AppLogo({super.key, this.size = 85});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [kTealLight, kPrimary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(size * 0.28),
        border: Border.all(color: Colors.white.withOpacity(0.3), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: kTealMid.withOpacity(0.4),
            blurRadius: size * 0.21,
            offset: Offset(0, size * 0.09),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(Icons.crop_free_rounded,
              size: size * 0.75, color: Colors.white.withOpacity(0.9)),
          Icon(Icons.eco_rounded, size: size * 0.38, color: kLeaf),
          Positioned(
            top: size * 0.09,
            right: size * 0.09,
            child: Container(
              padding: EdgeInsets.all(size * 0.035),
              decoration: const BoxDecoration(
                color: kAmber,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.analytics_rounded,
                  size: size * 0.14, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

// Gradient header with the logo, used on the login and home screens.
class BrandHeader extends StatelessWidget {
  const BrandHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(16, top + 8, 16, 28),
      decoration: const BoxDecoration(
        gradient: kHeaderGradient,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: Column(
        children: [
          const Align(
            alignment: AlignmentDirectional.centerEnd,
            child: LangButton(),
          ),
          const SizedBox(height: 4),
          const AppLogo(),
          const SizedBox(height: 12),
          const Text(
            'AllergenApp',
            style: TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            tr('tagline'),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withOpacity(0.85),
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

// Top bar with the same gradient, used on the inner screens.
AppBar gradAppBar(String title) => AppBar(
      title: Text(title),
      actions: const [LangButton()],
      backgroundColor: Colors.transparent,
      foregroundColor: Colors.white,
      flexibleSpace: Container(
        decoration: const BoxDecoration(gradient: kHeaderGradient),
      ),
    );

// Button that switches between Arabic and English.
class LangButton extends StatelessWidget {
  const LangButton({super.key});

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: appState.toggleLang,
      icon: const Icon(Icons.language, color: Colors.white),
      label: Text(tr('language'), style: const TextStyle(color: Colors.white)),
    );
  }
}
