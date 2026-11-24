import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // HapticFeedback
import 'package:intl/intl.dart';
import 'global.dart';
import 'package:percent_indicator/percent_indicator.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class Exercise {
  final String imagePath;
  final String title;
  final String duration;
  final String category;
  final Color categoryColor;
  final String moveto;

  const Exercise({
    required this.imagePath,
    required this.title,
    required this.duration,
    required this.category,
    required this.categoryColor,
    required this.moveto,
  });
}

class ExerciseCard extends StatelessWidget {
  final Exercise exercise;
  final VoidCallback onPressed;
  final String buttonText;

  const ExerciseCard({
    Key? key,
    required this.exercise,
    required this.onPressed,
    this.buttonText = 'Start',
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.asset(
                exercise.imagePath,
                width: 80,
                height: 80,
                fit: BoxFit.cover,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          exercise.title,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: exercise.categoryColor.withValues(alpha: .2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          exercise.category,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: exercise.categoryColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.access_time, size: 16, color: Colors.grey),
                      const SizedBox(width: 4),
                      Text(exercise.duration, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: exercise.categoryColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: IconButton(
                icon: const Icon(Icons.play_arrow, color: Colors.white),
                onPressed: onPressed,
                splashRadius: 24,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late Timer _timer;
  String _currentDate = '';

  StreamSubscription<QuerySnapshot>? _notesSub;
  StreamSubscription<QuerySnapshot>? _todaySessionsSub;
  int _unreadNotes = 0;
  int _lastUnreadCount = 0; // track last value we buzzed for

  final List<Exercise> _exercises = const [
    Exercise(
        imagePath: 'assets/images/catch.png',
        title: 'Catch Me if you can',
        duration: '5 minutes',
        category: 'Game',
        categoryColor: Colors.green,
        moveto: '/IGamepursuit'),
    Exercise(
        imagePath: 'assets/images/kill.png',
        title: 'Eye ninja',
        duration: '3 minutes',
        category: 'Game',
        categoryColor: Colors.green,
        moveto: '/IGameslash'),
    Exercise(
        imagePath: 'assets/images/find.png',
        title: 'Light out',
        duration: '2 minutes',
        category: 'Game',
        categoryColor: Colors.green,
        moveto: '/Gamelight'),
  ];

  @override
  void initState() {
    super.initState();
    _updateDate();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => _updateDate());
    _attachNotesListener();
    _attachTodaySessionsListener();
  }

  @override
  void dispose() {
    _timer.cancel();
    _notesSub?.cancel();
    _todaySessionsSub?.cancel();
    super.dispose();
  }

  void _updateDate() {
    setState(() {
      _currentDate = DateFormat('dd MMM, yyyy').format(DateTime.now());
    });
  }

  Future<void> _buzz() async {
    try {
      await HapticFeedback.vibrate();        // your working path on other pages
      await HapticFeedback.lightImpact();    // extra for iOS
    } catch (_) {}
  }

  void _attachNotesListener() {
    if (Firebase.apps.isEmpty) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    _notesSub?.cancel();
    _notesSub = FirebaseFirestore.instance
        .collection('patients')
        .doc(uid)
        .collection('notes')
        .snapshots()
        .listen((qs) {
      final cnt = qs.docs.where((d) => (d.data()['status'] ?? 'complete') != 'read').length;

      final increased = cnt > _lastUnreadCount; // compare to last seen value
      if (mounted) {
        setState(() {
          _unreadNotes = cnt;
        });
      }

      // vibrate AFTER UI updated and only when it increased
      if (increased) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _buzz();
        });
      }

      _lastUnreadCount = cnt; // update tracker
    });
  }

  void _attachTodaySessionsListener() {
    if (Firebase.apps.isEmpty) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final now = DateTime.now();
    final startOfToday = DateTime(now.year, now.month, now.day);
    _todaySessionsSub?.cancel();
    _todaySessionsSub = FirebaseFirestore.instance
        .collection('patients')
        .doc(uid)
        .collection('sessions')
        .where(
          'endedAt',
          isGreaterThanOrEqualTo: Timestamp.fromDate(startOfToday),
        )
        .snapshots()
        .listen(
      (qs) {
        final completedCount = qs.docs
            .where((d) => (d.data()['status'] ?? 'completed') == 'completed')
            .length;
        dayrecord = completedCount;
        if (mounted) {
          setState(() {});
        }
      },
      onError: (_) {
        // Keep local dayrecord fallback if offline
      },
    );
  }

  void _onStartPressed() {
    if (eyetype == "Eso" || eyetype == "Exo") {
      Navigator.pushNamed(context, '/IPencil');
    } else {
      Navigator.pushNamed(context, '/Select');
    }
  }

  void _onStatsPressed() => Navigator.pushNamed(context, '/Stat');
  void _onCalibPressed() => Navigator.pushNamed(context, '/EyeCalib');

  String _ago(DateTime when) {
    final now = DateTime.now();
    final diff = now.difference(when);
    if (diff.inSeconds < 45) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) return '${diff.inHours} hr ago';
    if (diff.inDays < 30) return '${diff.inDays} day${diff.inDays == 1 ? '' : 's'} ago';
    final months = (diff.inDays / 30).floor();
    return '$months mo ago';
  }

  Future<void> _openNotes() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final width = MediaQuery.of(context).size.width;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: BoxConstraints(minWidth: width, maxWidth: width),
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) {
        final stream = FirebaseFirestore.instance
            .collection('patients')
            .doc(uid)
            .collection('notes')
            .snapshots();

        return StreamBuilder<QuerySnapshot>(
          stream: stream,
          builder: (context, snap) {
            if (snap.hasError) {
              return const Padding(
                padding: EdgeInsets.all(24),
                child: Text('Failed to load notes', style: TextStyle(color: Colors.red)),
              );
            }

            final rawDocs = snap.data?.docs ?? <QueryDocumentSnapshot>[];
            final items = rawDocs.map((d) {
              final m = d.data() as Map<String, dynamic>;
              final ts = m['sentAt'];
              final when = ts is Timestamp ? ts.toDate() : DateTime.fromMillisecondsSinceEpoch(0);
              final status = (m['status'] ?? 'complete').toString();
              final text = (m['text'] ?? '').toString();
              return ({
                'ref': d.reference,
                'when': when,
                'status': status,
                'text': text,
              });
            }).toList()
              ..sort((a, b) => (b['when'] as DateTime).compareTo(a['when'] as DateTime));

            final unreadRefs = items
                .where((e) => e['status'] != 'read')
                .map((e) => e['ref'] as DocumentReference)
                .toList();

            if (snap.hasData && unreadRefs.isNotEmpty) {
              WidgetsBinding.instance.addPostFrameCallback((_) async {
                final batch = FirebaseFirestore.instance.batch();
                for (final ref in unreadRefs) {
                  batch.update(ref, {'status': 'read'});
                }
                try {
                  await batch.commit();
                } catch (_) {}
              });
            }

            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 12,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    height: 4,
                    width: 60,
                    decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(999)),
                  ),
                  const SizedBox(height: 12),
                  const Text('Doctor Notes', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  if (snap.connectionState == ConnectionState.waiting)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 32),
                      child: CircularProgressIndicator(),
                    )
                  else if (items.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 32),
                      child: Text('No notes', style: TextStyle(color: Colors.black54)),
                    )
                  else
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: items.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, i) {
                          final e = items[i];
                          final when = e['when'] as DateTime;
                          final isUnread = e['status'] != 'read';
                          return ListTile(
                            leading: Icon(Icons.note, color: isUnread ? Colors.red : Colors.black54),
                            title: Text(
                              e['text'] as String,
                              style: TextStyle(color: isUnread ? Colors.red : Colors.black87),
                            ),
                            subtitle: Text(_ago(when)),
                          );
                        },
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final displayName = '${globalName} ${globalSurname}'.trim();

    final int sessionsDoneToday = dayrecord;
    final double percent = (sessionsDoneToday / 3).clamp(0.0, 1.0);

    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset('assets/images/strabismus2.png', fit: BoxFit.cover),
          ),
          SafeArea(
            child: DefaultTextStyle.merge(
              style: const TextStyle(color: Colors.black),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // HEADER
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text('Welcome back', style: TextStyle(fontSize: 16)),
                                SizedBox(width: 6),
                                Icon(Icons.waving_hand, size: 18, color: Color(0xFFF59E0B)),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(displayName, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                          ],
                        ),
                        IconButton(
                          onPressed: _openNotes,
                          icon: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              const Icon(Icons.notifications, size: 40, color: Colors.black),
                              if (_unreadNotes > 0)
                                Positioned(
                                  right: -2,
                                  top: -2,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: Colors.red,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text('$_unreadNotes',
                                        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                                  ),
                                ),
                            ],
                          ),
                          tooltip: 'Doctor notes',
                        ),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // PROGRESS CARD
                    Card(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      elevation: 2,
                      color: Colors.white.withValues(alpha: .8),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Today Goal', style: TextStyle(fontSize: 14)),
                                  const SizedBox(height: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.blue.withValues(alpha: .2),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Text('Therapy', style: TextStyle(fontSize: 12, color: Colors.blue)),
                                  ),
                                  const SizedBox(height: 8),
                                  const Text('Eye Therapy', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 12),
                                  const Row(
                                    children: [
                                      Icon(Icons.access_time, size: 16),
                                      SizedBox(width: 4),
                                      Text('5 Minutes'),
                                      SizedBox(width: 16),
                                      Icon(Icons.emoji_events, size: 16),
                                      SizedBox(width: 4),
                                      Text('3 times/day'),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  ElevatedButton(
                                    onPressed: _onStartPressed,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.white,
                                      shape: const StadiumBorder(),
                                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text('Continue',
                                            style: TextStyle(color: Colors.black, fontFamily: 'Poppins', fontSize: 12)),
                                        SizedBox(width: 8),
                                        Icon(Icons.arrow_forward, size: 18),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            CircularPercentIndicator(
                              radius: 48,
                              lineWidth: 6,
                              percent: (percent.isNaN ? 0.0 : percent),
                              center: Text('${(percent * 100).toInt()}%',
                                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                              progressColor: Colors.green,
                              backgroundColor: Colors.white54,
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),
                    const Text('Recommendation', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),

                    Expanded(
                      child: ListView(
                        children: _exercises
                            .map((e) => ExerciseCard(
                                  exercise: e,
                                  buttonText: 'Do it',
                                  onPressed: () => Navigator.of(context).pushNamed(e.moveto),
                                ))
                            .toList(),
                      ),
                    ),

                    const SizedBox(height: 16),

                    Center(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          ElevatedButton(
                            onPressed: _onStatsPressed,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: Colors.black,
                              shape: const StadiumBorder(),
                              padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 16),
                            ),
                            child: const Text('Stats', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          ),
                          const SizedBox(width: 16),
                          ElevatedButton(
                            onPressed: _onCalibPressed,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: Colors.black,
                              shape: const StadiumBorder(),
                              padding: const EdgeInsets.symmetric(horizontal: 60, vertical: 16),
                            ),
                            child: const Text('Calibration', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
