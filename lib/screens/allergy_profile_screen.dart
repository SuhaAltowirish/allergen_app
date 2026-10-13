import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../app_state.dart';
import '../strings.dart';
import '../theme.dart';
import '../models.dart';
import '../widgets.dart';

// Screen 3: Allergy profile. The user selects the allergens to check for.
class AllergyProfileScreen extends StatefulWidget {
  const AllergyProfileScreen({super.key});

  @override
  State<AllergyProfileScreen> createState() => _AllergyProfileScreenState();
}

class _AllergyProfileScreenState extends State<AllergyProfileScreen> {
  late Set<String> _selected;

  @override
  void initState() {
    super.initState();
    _selected = Set.from(appState.allergens);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: gradAppBar(tr('myAllergies')),
      body: ResponsiveBody(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('chooseAllergens'),
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                tr('chooseHint'),
                style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 16),
              Expanded(
                // Number of columns depends on the screen width.
                child: LayoutBuilder(
                  builder: (context, c) {
                    final cols = c.maxWidth > 480 ? 3 : 2;

                    return GridView.count(
                      crossAxisCount: cols,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 2.2,
                      children: kAllergenIcons.entries.map((e) {
                        final on = _selected.contains(e.key);

                        return InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => setState(() {
                            on ? _selected.remove(e.key) : _selected.add(e.key);
                          }),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: on
                                  ? const Color(0xFFECFDF5)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: on ? kPrimary : const Color(0xFFE2E8F0),
                                width: on ? 2 : 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  e.value,
                                  color: on
                                      ? kPrimary
                                      : const Color(0xFF94A3B8),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    tr('a_${e.key}'),
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontWeight: on
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                      color: on
                                          ? kPrimary
                                          : const Color(0xFF334155),
                                    ),
                                  ),
                                ),
                                if (on)
                                  const Icon(
                                    Icons.check_circle_rounded,
                                    color: kPrimary,
                                    size: 20,
                                  ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    );
                  },
                ),
              ),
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
                  onPressed: () async {
                    // INTEGRATION (Ghala): also save the selection in Firebase.
                    try {
                      final user = FirebaseAuth.instance.currentUser;

                      if (user == null) {
                        if (!context.mounted) return;

                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Please login first')),
                        );
                        return;
                      }

                      await FirebaseFirestore.instance
                          .collection('users')
                          .doc(user.uid)
                          .set({
                            'allergens': _selected.toList(),
                          }, SetOptions(merge: true));

                      if (!context.mounted) return;

                      appState.setAllergens(_selected);

                      ScaffoldMessenger.of(context)
                          .showSnackBar(SnackBar(content: Text(tr('saved'))));

                      Navigator.pop(context);
                    } catch (e) {
                      if (!context.mounted) return;

                      ScaffoldMessenger.of(context)
                          .showSnackBar(SnackBar(content: Text('Error: $e')));
                    }
                  },
                  child: Text(tr('save'), style: const TextStyle(fontSize: 16)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
