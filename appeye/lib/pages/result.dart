import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:visionalign/models/attempt.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'global.dart';

class ResultPage extends StatefulWidget {
  const ResultPage({super.key});

  @override
  State<ResultPage> createState() => _ResultPageState();
}

class _ResultPageState extends State<ResultPage> {
  bool _saving = false;

  String _devicePlatform() {
    if (kIsWeb) return 'web';
    if (Platform.isIOS) return 'ios';
    if (Platform.isAndroid) return 'android';
    return 'other';
  }

  // Firestore write: session + progression (0–100) on patients/{uid}
  Future<void> _saveSessionToFirestore({
    required BuildContext context,
    required String exercise,
    required bool showAccuracy,
    required bool showScore,
    required bool showTime,
    required double accuracyValue,
    required int scoreValue,
    required Duration takenTime,
    required int totalCompleted,
    required int totalTarget,
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Not signed in. Session not saved.')),
      );
      return;
    }

    final now = DateTime.now();
    final payload = <String, dynamic>{
      'exercise': exercise,
      'status': 'completed',
      'endedAt': Timestamp.fromDate(now),
      'device': _devicePlatform(),
      'metricType': showAccuracy
          ? 'accuracy'
          : showScore
              ? 'score'
              : showTime
                  ? 'duration'
                  : 'unknown',
      'accuracy': showAccuracy ? accuracyValue : null,
      'score': showScore ? scoreValue : null,
      'durationSec': showTime ? takenTime.inSeconds : null,
      'durationMin': showTime ? takenTime.inSeconds / 60.0 : null,
    };

    final sessionsCol = FirebaseFirestore.instance
        .collection('patients')
        .doc(uid)
        .collection('sessions');
    await sessionsCol.add(payload);

    final progressionPct = (totalTarget > 0)
        ? ((totalCompleted / totalTarget) * 100).clamp(0, 100).round()
        : 0;

    await FirebaseFirestore.instance.collection('patients').doc(uid).set({
      'lastSessionAt': Timestamp.fromDate(now),
      'progression': progressionPct, // store 0–100
    }, SetOptions(merge: true));
  }

  @override
  Widget build(BuildContext context) {
    // which metric to show
    final showAccuracy = [
          'pencil',
          'look',
          'pursuit',
          'saccadic',
        ].contains(lastplayed) &&
        lastplayed != 'gamepursuit';
    final showScore = lastplayed == 'gamepursuit';
    final showTime = ['gamelight', 'gameslash'].contains(lastplayed);

    // stars
    int filledStars;
    if (showScore) {
      if (score >= 15000) {
        filledStars = 3;
      } else if (score >= 10000) {
        filledStars = 2;
      } else if (score >= 8000) {
        filledStars = 1;
      } else {
        filledStars = 0;
      }
    } else if (showAccuracy) {
      if (accuracy >= 80) {
        filledStars = 3;
      } else if (accuracy >= 65) {
        filledStars = 2;
      } else if (accuracy >= 50) {
        filledStars = 1;
      } else {
        filledStars = 0;
      }
    } else if (showTime) {
      final secs = takentime.inSeconds;
      if (secs < 15) {
        filledStars = 3;
      } else if (secs < 30) {
        filledStars = 2;
      } else if (secs < 40) {
        filledStars = 1;
      } else {
        filledStars = 0;
      }
    } else {
      filledStars = 0;
    }

    // local counts
    final pencilCount = Hive.box<Attempt>('pencil').length;
    final saccadicCount = Hive.box<Attempt>('saccadic').length;
    final pursuitCount = Hive.box<Attempt>('pursuit').length;
    final lookCount = Hive.box<Attempt>('look').length;
    final totalCompleted = pencilCount + saccadicCount + pursuitCount + lookCount;

    // app-wide target for progression
    const totalSessions = 30; // keep in sync with StatsPage
    final progression = (totalCompleted / totalSessions).clamp(0.0, 1.0);

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
              child:
                  Image.asset('assets/images/strabismus2.png', fit: BoxFit.cover)),
          Positioned.fill(child: Container()),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .85),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: const [
                          BoxShadow(
                              color: Colors.black26,
                              blurRadius: 8,
                              offset: Offset(0, 4))
                        ],
                      ),
                      child: Column(
                        children: [
                          const Text('Session completed!',
                              style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.black87)),
                          const SizedBox(height: 8),
                          const Text('Great Job!',
                              style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.black54)),
                          const SizedBox(height: 24),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(
                              3,
                              (i) => Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 4),
                                child: Icon(
                                    i < filledStars
                                        ? Icons.star
                                        : Icons.star_border,
                                    size: 36,
                                    color: Colors.amber),
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          if (showScore)
                            Text('Score: ${score.toInt()}',
                                style: const TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black87))
                          else if (showAccuracy)
                            Text('Accuracy: ${accuracy.toStringAsFixed(0)}%',
                                style: const TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black87))
                          else if (showTime)
                            Text(
                                'Duration: ${_formatDuration(takentime.inSeconds.toDouble())}',
                                style: const TextStyle(
                                    fontSize: 26,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black87)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 40),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 20),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .85),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: const [
                          BoxShadow(
                              color: Colors.black26,
                              blurRadius: 6,
                              offset: Offset(0, 3))
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Progression',
                              style: TextStyle(
                                  fontSize: 18,
                                  fontStyle: FontStyle.italic,
                                  color: Colors.black87)),
                          const SizedBox(height: 12),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: progression,
                              backgroundColor: Colors.grey[300],
                              color: Colors.lightBlueAccent,
                              minHeight: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 48),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            const Color.fromARGB(233, 128, 168, 193),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 48, vertical: 16),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        elevation: 4,
                      ),
                      onPressed: _saving
                          ? null
                          : () async {
                              setState(() => _saving = true);
                              try {
                                dayrecord++;
                                await _saveSessionToFirestore(
                                  context: context,
                                  exercise: lastplayed,
                                  showAccuracy: showAccuracy,
                                  showScore: showScore,
                                  showTime: showTime,
                                  accuracyValue: accuracy,
                                  scoreValue: score.toInt(),
                                  takenTime: takentime,
                                  totalCompleted: totalCompleted,
                                  totalTarget: totalSessions,
                                );
                                if (context.mounted) {
                                  Navigator.pushReplacementNamed(
                                      context, '/HubPage');
                                }
                              } catch (e) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('Save failed: $e')),
                                  );
                                }
                              } finally {
                                if (mounted) {
                                  setState(() => _saving = false);
                                }
                              }
                            },
                      child: _saving
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Save & Return to Hub',
                              style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDuration(double seconds) {
    final d = Duration(seconds: seconds.round());
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final secs = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$secs';
  }
}
