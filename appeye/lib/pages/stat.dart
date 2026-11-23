import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:hive/hive.dart';
import 'package:visionalign/models/attempt.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class StatsPage extends StatefulWidget {
  static const int _totalSessions = 30; // keep in sync with ResultPage
  StatsPage({Key? key}) : super(key: key);
  @override
  _StatsPageState createState() => _StatsPageState();
}

class _StatsPageState extends State<StatsPage> {
  String _selectedMethod = 'All';
  final List<String> _methods = ['All', 'pencil', 'saccadic', 'pursuit', 'look'];

  bool _syncing = false;
  String? _syncMsg;

  List<double> _getAccuracies(String method) {
    if (method == 'All') {
      final pencil = Hive.box<Attempt>('pencil').values.map((e) => e.accuracy);
      final sacc = Hive.box<Attempt>('saccadic').values.map((e) => e.accuracy);
      final pursuit = Hive.box<Attempt>('pursuit').values.map((e) => e.accuracy);
      final look = Hive.box<Attempt>('look').values.map((e) => e.accuracy);
      return [...pencil, ...sacc, ...pursuit, ...look];
    } else {
      return Hive.box<Attempt>(method).values.map((e) => e.accuracy).toList();
    }
  }

  Future<void> _resetProgress() async {
    await Hive.box<Attempt>('pencil').clear();
    await Hive.box<Attempt>('saccadic').clear();
    await Hive.box<Attempt>('pursuit').clear();
    await Hive.box<Attempt>('look').clear();
    setState(() {
      _syncMsg = 'Local progress reset';
    });
  }

  // Sync to Firestore and also update patients/{uid}.progression (0–100)
  Future<void> _syncToCloud() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      setState(() => _syncMsg = 'Not signed in');
      return;
    }

    setState(() {
      _syncing = true;
      _syncMsg = null;
    });

    try {
      final patients = FirebaseFirestore.instance.collection('patients');
      final sessionsCol = patients.doc(uid).collection('sessions');

      Future<void> _pushBox(String boxName) async {
        final box = Hive.box<Attempt>(boxName);
        for (final key in box.keys) {
          final Attempt? a = box.get(key);
          if (a == null) continue;
          final docId = 'hive_${boxName}_$key';
          final docRef = sessionsCol.doc(docId);
          if ((await docRef.get()).exists) continue;
          await docRef.set({
            'exercise': boxName,
            'status': 'completed',
            'metricType': 'accuracy',
            'accuracy': a.accuracy,
            'endedAt': FieldValue.serverTimestamp(),
            'source': 'hive',
          });
        }
      }

      await _pushBox('pencil');
      await _pushBox('saccadic');
      await _pushBox('pursuit');
      await _pushBox('look');

      // compute progression and write to patient doc
      final totalLocal = _getAccuracies('All').length;
      final progressionPct =
          ((totalLocal / StatsPage._totalSessions) * 100).clamp(0, 100).round();

      await patients.doc(uid).set({
        'lastSessionAt': FieldValue.serverTimestamp(),
        'progression': progressionPct,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (!mounted) return;
      setState(() => _syncMsg = 'Sync complete');
    } catch (_) {
      if (!mounted) return;
      setState(() => _syncMsg = 'Sync failed');
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final allAccuracies = _getAccuracies('All');
    final int allCompleted = allAccuracies.length;
    final double allProgress =
        (allCompleted / StatsPage._totalSessions).clamp(0.0, 1.0);
    final String allProgressPct = '${(allProgress * 100).toStringAsFixed(1)}%';

    final accuracies = _getAccuracies(_selectedMethod);
    final int completed = accuracies.length;
    final spots = List<FlSpot>.generate(
      completed,
      (i) => FlSpot(i.toDouble() + 1, accuracies[i]),
    );
    final double best = accuracies.isNotEmpty ? accuracies.reduce((a, b) => a > b ? a : b) : 0.0;
    final double avgValue =
        accuracies.isNotEmpty ? accuracies.reduce((a, b) => a + b) / completed : 0.0;
    final String avgText = avgValue.toStringAsFixed(1);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
        title: const Text('Statistic', style: TextStyle(color: Colors.black87)),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: DropdownButton<String>(
              value: _selectedMethod,
              underline: const SizedBox(),
              icon: const Icon(Icons.filter_list, color: Colors.black87),
              items: _methods
                  .map((m) => DropdownMenuItem(
                        value: m,
                        child: Text(m == 'All' ? 'All' : m[0].toUpperCase() + m.substring(1),
                            style: const TextStyle(color: Colors.black87)),
                      ))
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _selectedMethod = value);
              },
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          Positioned.fill(child: Image.asset('assets/images/strabismus2.png', fit: BoxFit.cover)),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, kToolbarHeight + 16, 16, 16),
            child: Column(
              children: [
                const SizedBox(height: 40),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Progression',
                        style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black87)),
                    Text(allProgressPct,
                        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.teal)),
                  ],
                ),
                const SizedBox(height: 12),
                LinearProgressIndicator(
                  value: allProgress,
                  backgroundColor: Colors.grey.shade300,
                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.teal),
                  minHeight: 8,
                ),
                const SizedBox(height: 24),
                Card(
                  color: Colors.white70,
                  elevation: 2,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _StatTile(label: 'Total Session', value: '$completed'),
                        _StatTile(label: 'Best Accuracy', value: '${best.toStringAsFixed(1)}%'),
                        _StatTile(label: 'Average Accuracy', value: '$avgText%'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  height: 200,
                  child: LineChart(
                    LineChartData(
                      minY: 0,
                      maxY: 100,
                      gridData: FlGridData(
                        show: true,
                        drawVerticalLine: false,
                        horizontalInterval: 20,
                        getDrawingHorizontalLine: (y) =>
                            FlLine(color: Colors.grey.withValues(alpha: .3), strokeWidth: 1, dashArray: [5, 5]),
                      ),
                      extraLinesData: ExtraLinesData(
                        horizontalLines: [
                          HorizontalLine(
                            y: 80,
                            color: Colors.redAccent.withValues(alpha: .7),
                            strokeWidth: 2,
                            dashArray: [4, 4],
                          ),
                        ],
                      ),
                      borderData: FlBorderData(
                        show: true,
                        border: const Border(
                          bottom: BorderSide(color: Colors.black54, width: 1),
                          left: BorderSide(color: Colors.black54, width: 1),
                          top: BorderSide(color: Colors.transparent),
                          right: BorderSide(color: Colors.transparent),
                        ),
                      ),
                      titlesData: FlTitlesData(
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            interval: 1,
                            getTitlesWidget: (x, _) {
                              final idx = x.toInt() - 1;
                              if (idx < 0 || idx >= completed) return const SizedBox();
                              return const Text('•', style: TextStyle(fontSize: 12, color: Colors.black87));
                            },
                          ),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            interval: 20,
                            getTitlesWidget: (y, _) =>
                                Text('${y.toInt()}%', style: const TextStyle(fontSize: 9, color: Colors.black54)),
                          ),
                        ),
                        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      ),
                      lineBarsData: [
                        LineChartBarData(
                          spots: List<FlSpot>.from(spots),
                          isCurved: true,
                          curveSmoothness: 0.3,
                          barWidth: 3,
                          color: Colors.teal,
                          dotData: FlDotData(show: true),
                          belowBarData: BarAreaData(
                            show: true,
                            gradient: LinearGradient(
                              colors: [Colors.teal.withValues(alpha: .3), Colors.transparent],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _syncing ? null : _syncToCloud,
                        child: _syncing
                            ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                            : const Text('Sync to Cloud'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _resetProgress,
                        child: const Text('Reset Progress'),
                      ),
                    ),
                  ],
                ),
                if (_syncMsg != null) ...[
                  const SizedBox(height: 8),
                  Text(_syncMsg!, style: const TextStyle(color: Colors.black87)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label, value;
  const _StatTile({required this.label, required this.value});
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.black54)),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87)),
      ],
    );
  }
}
