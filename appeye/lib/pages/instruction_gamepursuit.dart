import 'package:flutter/material.dart';

class InstructionGamePursuit extends StatefulWidget {
  const InstructionGamePursuit({Key? key}) : super(key: key);

  @override
  _InstructionGamePursuitState createState() => _InstructionGamePursuitState();
}

class _InstructionGamePursuitState extends State<InstructionGamePursuit> {
  // 4 placeholder image paths
  final List<String> _cards = [
    'assets/images/instruction1.png',
    'assets/images/instructiongamep2.png',
    'assets/images/instructiongamep3.png',
    'assets/images/instruction4.png',
  ];

  int _currentIndex = 0;

  void _onCardTap() {
    if (_currentIndex < _cards.length - 1) {
      setState(() => _currentIndex++);
    } else {
      Navigator.pushNamed(context, '/Gamepursuit');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text('Instructions'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Background image
          Positioned.fill(
            child: Image.asset(
              'assets/images/strabismus2.png',
              fit: BoxFit.cover,
            ),
          ),

          // Center content (card + label)
          Center(
            child: GestureDetector(
              onTap: _onCardTap,
              behavior: HitTestBehavior.opaque,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // The instruction card
                  Card(
                    elevation: 8,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    margin: const EdgeInsets.symmetric(horizontal: 24),
                    child: AspectRatio(
                      aspectRatio: 4 / 5,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.asset(
                              _cards[_currentIndex],
                              fit: BoxFit.cover,
                            ),
                            Positioned(
                              top: 12,
                              right: 12,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.black54,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '${_currentIndex + 1}/${_cards.length}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Tap-to-continue label
                  const Text(
                    'Tap to continue',
                    style: TextStyle(
                      fontSize: 18,
                      color: Color.fromARGB(179, 32, 10, 197),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Optional Skip button
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: TextButton(
                onPressed: () => Navigator.pushNamed(context, '/Gamepursuit'),
                child: const Text(
                  'Skip',
                  style: TextStyle(color: Color.fromARGB(255, 0, 0, 0)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
