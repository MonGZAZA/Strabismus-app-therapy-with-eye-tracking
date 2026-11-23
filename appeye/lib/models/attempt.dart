import 'package:hive/hive.dart';

part 'attempt.g.dart';

@HiveType(typeId: 0)                           // unique adapter ID
class Attempt {
  @HiveField(0)
  final double accuracy;                       

  Attempt(this.accuracy);
}
