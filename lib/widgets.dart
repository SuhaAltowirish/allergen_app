import 'package:flutter/material.dart';
import 'app_state.dart';
import 'strings.dart';
import 'theme.dart';

// Rebuilds its child when the language or the theme changes.
class AppStateBuilder extends StatelessWidget {
  final WidgetBuilder builder;
  const AppStateBuilder({super.key, required this.builder});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) => builder(context),
    );
  }
}

// Soft decorative background: light blobs and faint icons related to the logo.
class AppBackdrop extends StatelessWidget {
  const AppBackdrop({super.key});

  Widget _blob(double size, Color color) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
        ),
      );

  Widget _deco(IconData icon, double size, double angle, Color color) =>
      Transform.rotate(
        angle: angle,
        child: Icon(icon, size: size, color: color),
      );

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    final tint = (dark ? kTealLight : kPrimary).withValues(alpha: dark ? 0.09 : 0.08);

    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, c) {
          final w = c.maxWidth;
          final h = c.maxHeight;

          return Stack(
            children: [
              Positioned(
                top: -w * 0.25,
                right: -w * 0.2,
                child: _blob(w * 0.7, tint.withValues(alpha: dark ? 0.16 : 0.14)),
              ),
              Positioned(
                bottom: -w * 0.3,
                left: -w * 0.25,
                child: _blob(
                  w * 0.8,
                  kAmber.withValues(alpha: dark ? 0.08 : 0.10),
                ),
              ),
              Positioned(
                top: h * 0.12,
                left: w * 0.07,
                child: _deco(Icons.eco_rounded, 46, -0.4, tint),
              ),
              Positioned(
                top: h * 0.40,
                right: w * 0.06,
                child: _deco(Icons.grain_rounded, 38, 0.3, tint),
              ),
              Positioned(
                bottom: h * 0.20,
                left: w * 0.12,
                child: _deco(Icons.qr_code_2_rounded, 40, 0.2, tint),
              ),
              Positioned(
                bottom: h * 0.06,
                right: w * 0.14,
                child: _deco(Icons.shield_outlined, 44, -0.2, tint),
              ),
            ],
          );
        },
      ),
    );
  }
}

// Limits the content width so the layout looks good on tablets and wide screens.
class ResponsiveBody extends StatelessWidget {
  final Widget child;
  const ResponsiveBody({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final content = Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: child,
          ),
        );

        // Inside a scroll view the height is unbounded: the background
        // simply follows the size of the content.
        if (!c.hasBoundedHeight) {
          return Stack(
            children: [
              const Positioned.fill(child: AppBackdrop()),
              content,
            ],
          );
        }

        return Stack(
          fit: StackFit.expand,
          children: [const AppBackdrop(), content],
        );
      },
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
        border: Border.all(color: Colors.white.withValues(alpha: 0.3), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: kTealMid.withValues(alpha: 0.4),
            blurRadius: size * 0.21,
            offset: Offset(0, size * 0.09),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(Icons.crop_free_rounded,
              size: size * 0.75, color: Colors.white.withValues(alpha: 0.9)),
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
    return AppStateBuilder(
      builder: (context) => Container(
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        padding: EdgeInsets.fromLTRB(16, top + 8, 16, 28),
        decoration: const BoxDecoration(
          gradient: kHeaderGradient,
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
        ),
        child: Stack(
          alignment: AlignmentDirectional.topCenter,
          children: [
            // Light decorations related to the logo.
            Positioned(
              left: -10,
              bottom: -6,
              child: Icon(Icons.eco_rounded,
                  size: 90, color: Colors.white.withValues(alpha: 0.07)),
            ),
            Positioned(
              right: 30,
              bottom: 0,
              child: Icon(Icons.qr_code_2_rounded,
                  size: 64, color: Colors.white.withValues(alpha: 0.06)),
            ),
            Column(
              children: [
                const Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [ThemeButton(), LangButton()],
                  ),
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
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// Top bar with the same gradient, used on the inner screens.
AppBar gradAppBar(String title) => AppBar(
      title: Text(title),
      actions: const [ThemeButton(), LangButton()],
      backgroundColor: Colors.transparent,
      foregroundColor: Colors.white,
      flexibleSpace: Container(
        decoration: const BoxDecoration(gradient: kHeaderGradient),
      ),
    );

// Light / dark switch with a smooth icon animation.
class ThemeButton extends StatelessWidget {
  const ThemeButton({super.key});

  @override
  Widget build(BuildContext context) {
    return AppStateBuilder(
      builder: (context) {
        final dark = context.isDark;
        return IconButton(
          tooltip: dark ? tr('lightMode') : tr('darkMode'),
          onPressed: () => appState.toggleTheme(currentlyDark: dark),
          icon: AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            transitionBuilder: (child, anim) => RotationTransition(
              turns: Tween<double>(begin: 0.75, end: 1).animate(anim),
              child: FadeTransition(opacity: anim, child: child),
            ),
            child: Icon(
              dark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
              key: ValueKey(dark),
              color: Colors.white,
            ),
          ),
        );
      },
    );
  }
}

// Language menu: standard Arabic, Najdi dialect or English.
class LangButton extends StatelessWidget {
  const LangButton({super.key});

  String get _label {
    switch (appState.lang) {
      case AppLang.arabic:
        return 'العربية';
      case AppLang.najdi:
        return 'نجدي';
      case AppLang.english:
        return 'English';
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppStateBuilder(
      builder: (context) => PopupMenuButton<AppLang>(
        initialValue: appState.lang,
        onSelected: appState.setLang,
        itemBuilder: (_) => const [
          PopupMenuItem(value: AppLang.arabic, child: Text('العربية (فصحى)')),
          PopupMenuItem(value: AppLang.najdi, child: Text('العربية (نجدية)')),
          PopupMenuItem(value: AppLang.english, child: Text('English')),
        ],
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.language, color: Colors.white),
              const SizedBox(width: 4),
              Text(_label, style: const TextStyle(color: Colors.white)),
            ],
          ),
        ),
      ),
    );
  }
}
