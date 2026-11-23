// lib/pages/register.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'global.dart';

/// Model for a strabismus condition
class StrabismusCondition {
  final String title;
  final String subtitle;
  final String imagePath;

  StrabismusCondition({
    required this.title,
    required this.subtitle,
    required this.imagePath,
  });
}

/// Which eye the user selected
enum EyeSide { left, right }

/// Custom slider track that shows green→yellow→red
class GradientSliderTrackShape extends SliderTrackShape with BaseSliderTrackShape {
  const GradientSliderTrackShape();

  @override
  Rect getPreferredRect({
    required RenderBox parentBox,
    Offset offset = Offset.zero,
    required SliderThemeData sliderTheme,
    bool isEnabled = false,
    bool isDiscrete = false,
  }) {
    final trackHeight = sliderTheme.trackHeight!;
    final overlayWidth = sliderTheme.overlayShape!.getPreferredSize(isEnabled, isDiscrete).width;
    final left = offset.dx + overlayWidth / 2;
    final width = parentBox.size.width - overlayWidth;
    final top = offset.dy + (parentBox.size.height - trackHeight) / 2;
    return Rect.fromLTWH(left, top, width, trackHeight);
  }

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required Animation<double> enableAnimation,
    bool isDiscrete = false,
    bool isEnabled = false,
    required RenderBox parentBox,
    Offset? secondaryOffset,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required Offset thumbCenter,
  }) {
    final trackRect = getPreferredRect(
      parentBox: parentBox,
      offset: offset,
      sliderTheme: sliderTheme,
      isEnabled: isEnabled,
      isDiscrete: isDiscrete,
    );
    final paint = Paint()
      ..shader = const LinearGradient(
        colors: [Colors.green, Colors.yellow, Colors.red],
        stops: [0.0, 0.5, 1.0],
      ).createShader(trackRect);
    context.canvas.drawRRect(
      RRect.fromRectAndRadius(trackRect, Radius.circular(trackRect.height / 2)),
      paint,
    );
  }
}

/// A single condition tile
class ConditionCard extends StatelessWidget {
  final StrabismusCondition condition;
  final bool isSelected;
  final VoidCallback onTap;

  const ConditionCard({
    super.key,
    required this.condition,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: isSelected ? Colors.blueAccent : const Color.fromARGB(230, 255, 255, 255),
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 4, spreadRadius: 2)],
          border: isSelected ? Border.all(color: Colors.blue, width: 2) : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 30,
              backgroundColor: Colors.grey[200],
              backgroundImage: AssetImage(condition.imagePath),
            ),
            const SizedBox(height: 8),
            Text(
              condition.title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: isSelected ? Colors.white : Colors.black,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              condition.subtitle,
              style: TextStyle(
                fontSize: 12,
                color: isSelected ? Colors.white70 : Colors.black54,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The registration page where user picks side, condition & severity
class Register extends StatefulWidget {
  const Register({super.key});

  @override
  RegisterState createState() => RegisterState();
}

class RegisterState extends State<Register> {
  EyeSide? selectedSide;
  int? selectedConditionIndex;
  double severity = 15.0;
  static const double maxPd = 30.0;

  @override
  void initState() {
    super.initState();
    // Transparent status bar + dark icons
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
    ));
  }

  /// Short axis code for globals
  String _mapConditionToCode(String title) {
    switch (title) {
      case 'Esotropia':
        return 'Eso';
      case 'Exotropia':
        return 'Exo';
      case 'Hypertropia':
        return 'Hyper';
      case 'Hypotropia':
        return 'Hypo';
      default:
        return title;
    }
  }

  /// Full kind for Firestore
  String _kindFullFromTitle(String title) => title.toLowerCase(); // esotropia, exotropia, ...

  /// Severity bucket by PD
  String _severityBucket(int pd) {
    if (pd <= 10) return 'Mild';
    if (pd <= 20) return 'Moderate';
    return 'Severe';
  }

  Future<void> _saveSelectionToFirestore({
    required String uid,
    required String eyeSideValue,
    required String kindFull,
    required int pdValue,
    required String severityLabel,
    required String axisCode,
  }) async {
    await FirebaseFirestore.instance.collection('patients').doc(uid).set({
      'eyeSide': eyeSideValue,            // "Left" | "Right"
      'kind': kindFull,                   // "esotropia" | "exotropia" | ...
      'severity': severityLabel,          // "Mild" | "Moderate" | "Severe"
      'pd': pdValue,                      // numeric PD
      'axisCode': axisCode,               // "Eso" | "Exo" | "Hypo" | "Hyper" (optional helper)
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Widget build(BuildContext context) {
    final conditions = <StrabismusCondition>[
      StrabismusCondition(
          title: 'Esotropia', subtitle: 'Inward turning', imagePath: 'assets/images/eso.jpg'),
      StrabismusCondition(
          title: 'Exotropia', subtitle: 'Outward turning', imagePath: 'assets/images/exo.jpg'),
      StrabismusCondition(
          title: 'Hypotropia', subtitle: 'Downward turning', imagePath: 'assets/images/hypo.jpg'),
      StrabismusCondition(
          title: 'Hypertropia', subtitle: 'Upward turning', imagePath: 'assets/images/hyper.jpg'),
    ];

    final pdValue = severity.round();
    final severityLabel = _severityBucket(pdValue);

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Background
          Container(
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: AssetImage('assets/images/strabismus2.png'),
                fit: BoxFit.cover,
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 16),
                // Eye Side prompt
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    "What's your eye side?",
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold, fontFamily: 'Poppins'),
                  ),
                ),
                const SizedBox(height: 12),
                // Left / Right grid
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: GridView.count(
                    crossAxisCount: 2,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: 3,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    children: EyeSide.values.map((side) {
                      final isSel = selectedSide == side;
                      final label = side == EyeSide.left ? 'Left Eye' : 'Right Eye';
                      return GestureDetector(
                        onTap: () => setState(() {
                          selectedSide = side;
                          eyeside = side == EyeSide.left ? 'Left' : 'Right';
                        }),
                        child: Container(
                          decoration: BoxDecoration(
                            color: isSel
                                ? Colors.blueAccent
                                : const Color.fromARGB(230, 255, 255, 255),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSel ? Colors.blue : Colors.transparent,
                              width: 2,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              label,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: isSel ? FontWeight.bold : FontWeight.normal,
                                color: isSel ? Colors.white : Colors.black87,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),

                const SizedBox(height: 24),
                // Condition prompt
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    "What's your type of Strabismus?",
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold, fontFamily: 'Poppins'),
                  ),
                ),
                const SizedBox(height: 16),
                // Condition grid
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: AbsorbPointer(
                      absorbing: selectedSide == null,
                      child: Opacity(
                        opacity: selectedSide == null ? 0.5 : 1.0,
                        child: GridView.builder(
                          itemCount: conditions.length,
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 16,
                            mainAxisSpacing: 16,
                            childAspectRatio: 1.1,
                          ),
                          itemBuilder: (ctx, i) => ConditionCard(
                            condition: conditions[i],
                            isSelected: selectedConditionIndex == i,
                            onTap: () => setState(() {
                              selectedConditionIndex = i;
                              eyetype = _mapConditionToCode(conditions[i].title);
                            }),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // "Don't know? Find out HERE"
                if (selectedSide != null) ...[
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: ElevatedButton(
                      onPressed: () => Navigator.pushNamed(context, '/Hirsche'),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        backgroundColor: const Color.fromARGB(255, 125, 220, 255),
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                      ),
                      child: const Text(
                        "Don't know? Find out HERE",
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],

                // Severity slider
                if (selectedConditionIndex != null) ...[
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      children: [
                        Text(
                          'Severity: $pdValue PD ($severityLabel)',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            trackShape: const GradientSliderTrackShape(),
                            activeTrackColor: Colors.transparent,
                            inactiveTrackColor: Colors.transparent,
                            thumbColor: Colors.white,
                            overlayColor: Colors.white24,
                          ),
                          child: Slider(
                            value: severity,
                            min: 0,
                            max: maxPd,
                            divisions: maxPd.toInt(),
                            label: '$pdValue PD',
                            onChanged: (v) => setState(() => severity = v),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 12),
                // Continue button: save to Firestore then go Hub
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: ElevatedButton(
                    onPressed: (selectedConditionIndex != null)
                        ? () async {
                            // Set globals
                            pd = pdValue.toString(); // keep your existing global usage
                            final uid = FirebaseAuth.instance.currentUser?.uid;
                            if (uid == null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Not signed in')),
                              );
                              return;
                            }
                            final selectedTitle = conditions[selectedConditionIndex!].title;
                            final kindFull = _kindFullFromTitle(selectedTitle); // e.g. "esotropia"
                            final axisCode = _mapConditionToCode(selectedTitle); // e.g. "Eso"

                            try {
                              await _saveSelectionToFirestore(
                                uid: uid,
                                eyeSideValue: eyeside,      // "Left" | "Right"
                                kindFull: kindFull,         // "esotropia" | "exotropia" | ...
                                pdValue: pdValue,           // 0..30
                                severityLabel: severityLabel, // Mild | Moderate | Severe
                                axisCode: axisCode,
                              );
                              debugPrint('Saved to Firestore: {eyeSide:$eyeside, kind:$kindFull, pd:$pdValue, severity:$severityLabel, axis:$axisCode}');
                              if (!mounted) return;
                              Navigator.pushNamed(context, '/HubPage');
                            } catch (e) {
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Save failed: $e')),
                              );
                            }
                          }
                        : null,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      backgroundColor: const Color.fromARGB(255, 125, 220, 255),
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                    ),
                    child: const Text(
                      "Continue",
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),

                const SizedBox(height: 10),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
