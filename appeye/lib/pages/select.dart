import 'package:flutter/material.dart';
import 'global.dart';

class Select extends StatelessWidget {
  const Select({super.key});

  String type() {
    if (eyetype == "Eso") return "Esotropia";
    if (eyetype == "Exo") return "Exotropia";
    if (eyetype == "Hypo") return "Hypotropia";
    if (eyetype == "Hyper") return "Hypertropia";
    return "notfound";
  }

  @override
  Widget build(BuildContext context) {
    final options = [
      _TrainingOption(
        imagePath: 'assets/images/slowdot.png',
        label: 'Saccade Training',
        route: '/ISaccadia',
      ),
      _TrainingOption(
        imagePath: 'assets/images/fastdot.png',
        label: 'Pursuit Training',
        route: '/IPursuit',
      ),
      _TrainingOption(
        imagePath: 'assets/images/look.png',
        label: 'Look Training',
        route: '/ILook',
      ),
      
      // Add more options here as needed
    ];

    // Calculate number of rows (2 items per row)
    final rowCount = (options.length / 2).ceil();

    return Scaffold(
      body: Stack(
        children: [
          // Background image
          Positioned.fill(
            child: Image.asset(
              'assets/images/strabismus2.png',
              fit: BoxFit.cover,
            ),
          ),

          // Foreground content
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top bar
                  Row(
                    children: [
                      InkWell(
                        onTap: () => Navigator.pop(context),
                        borderRadius: BorderRadius.circular(30.0),
                        child: const CircleAvatar(
                          backgroundColor: Color(0xFFDDE6ED),
                          child: Icon(
                            Icons.arrow_back_ios_new,
                            color: Colors.black,
                            size: 25.0,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12.0),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(12.0),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: .9),
                            borderRadius: BorderRadius.circular(24.0),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Type of strabismus',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14.0,
                                ),
                              ),
                              Text(type()),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24.0),

                  // Training options: 2 per row
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(16.0),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .95),
                        borderRadius: BorderRadius.circular(24.0),
                      ),
                      child: ListView.builder(
                        itemCount: rowCount,
                        itemBuilder: (context, rowIndex) {
                          final firstIndex = rowIndex * 2;
                          final secondIndex = firstIndex + 1;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 16.0),
                            child: Row(
                              children: [
                                Expanded(child: options[firstIndex]),
                                const SizedBox(width: 16.0),
                                Expanded(
                                  child: secondIndex < options.length
                                      ? options[secondIndex]
                                      : const SizedBox.shrink(),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrainingOption extends StatelessWidget {
  final String imagePath;
  final String label;
  final String route;

  const _TrainingOption({
    required this.imagePath,
    required this.label,
    required this.route,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipOval(
          child: Image.asset(
            imagePath,
            width: 80.0,
            height: 80.0,
            fit: BoxFit.cover,
          ),
        ),
        const SizedBox(height: 8.0),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 12.0,
            fontWeight: FontWeight.w600,
            fontFamily: 'Poppins',
          ),
        ),
        const SizedBox(height: 8.0),
        ElevatedButton(
          onPressed: () => Navigator.pushNamed(context, route),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color.fromARGB(255, 162, 209, 228),
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16.0),
            ),
            textStyle: const TextStyle(
              fontFamily: 'Mitr',
              fontWeight: FontWeight.bold,
              fontSize: 16.0,
              letterSpacing: 1.5,
            ),
          ),
          child: const Text('START'),
        ),
      ],
    );
  }
}
