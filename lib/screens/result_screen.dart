import 'package:flutter/material.dart';
import '../strings.dart';
import '../theme.dart';
import '../models.dart';
import '../widgets.dart';

// Screen 5: Result (Safe / Unsafe / May Contain) with explanation and alternatives.
class ResultScreen extends StatelessWidget {
  final ScanResultUI result;
  const ResultScreen({super.key, required this.result});

  Color get _color {
    switch (result.status) {
      case SafetyStatus.safe:
        return kSafe;
      case SafetyStatus.unsafe:
        return kUnsafe;
      case SafetyStatus.mayContain:
        return kMay;
    }
  }

  IconData get _icon {
    switch (result.status) {
      case SafetyStatus.safe:
        return Icons.check_circle_rounded;
      case SafetyStatus.unsafe:
        return Icons.cancel_rounded;
      case SafetyStatus.mayContain:
        return Icons.warning_amber_rounded;
    }
  }

  String get _title => tr(result.status == SafetyStatus.safe
      ? 'safe'
      : result.status == SafetyStatus.unsafe
          ? 'unsafe'
          : 'may');

  String get _msg => tr(result.status == SafetyStatus.safe
      ? 'safeMsg'
      : result.status == SafetyStatus.unsafe
          ? 'unsafeMsg'
          : 'mayMsg');

  @override
  Widget build(BuildContext context) {
    return AppStateBuilder(builder: _buildScreen);
  }

  Widget _buildScreen(BuildContext context) {
    final dark = context.isDark;

    return Scaffold(
      appBar: gradAppBar(tr('result')),
      body: ResponsiveBody(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Status card
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: _color.withValues(alpha: dark ? 0.16 : 0.08),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _color, width: 2),
              ),
              child: Column(
                children: [
                  Icon(_icon, size: 64, color: _color),
                  const SizedBox(height: 8),
                  Text(_title,
                      style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: _color)),
                  const SizedBox(height: 6),
                  Text(result.productName,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(_msg,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: _color)),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Allergens found in the product
            if (result.matchedAllergens.isNotEmpty)
              _InfoCard(
                icon: Icons.report_gmailerrorred_rounded,
                title: tr('found'),
                color: _color,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: result.matchedAllergens
                      .map((k) => Chip(
                            avatar: Icon(kAllergenIcons[k] ?? Icons.warning,
                                size: 18, color: _color),
                            label: Text(tr('a_$k')),
                            backgroundColor:
                                _color.withValues(alpha: dark ? 0.16 : 0.08),
                            side: BorderSide(
                                color: _color.withValues(alpha: 0.4)),
                          ))
                      .toList(),
                ),
              ),

            // Explanation of the result
            _InfoCard(
              icon: Icons.info_outline_rounded,
              title: tr('why'),
              color: const Color(0xFF2563EB),
              child: Text(result.explanation,
                  style: const TextStyle(height: 1.5, fontSize: 14)),
            ),

            // Suggested safe alternatives
            _InfoCard(
              icon: Icons.lightbulb_rounded,
              title: tr('alternatives'),
              color: const Color(0xFF0284C7),
              child: result.alternativeProducts.isEmpty
                  ? Text(
                      result.status == SafetyStatus.safe
                          ? tr('noAlt')
                          : tr('noAltFound'),
                      style: TextStyle(color: context.textSub))
                  : Column(
                      children: result.alternativeProducts
                          .map((p) => ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                leading: const Icon(
                                    Icons.shopping_basket_outlined,
                                    color: Color(0xFF0284C7)),
                                title: Text(p),
                              ))
                          .toList(),
                    ),
            ),

            const SizedBox(height: 8),
            SizedBox(
              height: 50,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: kPrimary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.qr_code_scanner_rounded),
                label: Text(tr('scanAgain')),
              ),
            ),
            const SizedBox(height: 12),
            Text(tr('disclaimer'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
          ],
        ),
      ),
    );
  }
}

// Small card with a title, used in the result screen.
class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color color;
  final Widget child;

  const _InfoCard({
    required this.icon,
    required this.title,
    required this.color,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.borderCol),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(width: 8),
              Text(title,
                  style: TextStyle(
                      fontSize: 15, fontWeight: FontWeight.bold, color: color)),
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}
