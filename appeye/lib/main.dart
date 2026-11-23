import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:hive/hive.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:visionalign/config/env.dart';
import 'package:visionalign/pages/saccadiatrack.dart';
import 'firebase_options.dart';
import 'package:visionalign/services/eyedid_service.dart';
import 'package:visionalign/models/attempt.dart';
import 'package:visionalign/pages/hirsche.dart';
import 'package:visionalign/pages/calibration_page.dart';
import 'package:visionalign/pages/findcon.dart';
import 'package:visionalign/pages/instruction_gamepursuit.dart';
import 'package:visionalign/pages/instruction_gameslash.dart';
import 'package:visionalign/pages/instruction_look.dart';
import 'package:visionalign/pages/gamelight.dart';
import 'package:visionalign/pages/gamepursuit.dart';
import 'package:visionalign/pages/gameslash.dart';
import 'package:visionalign/pages/home.dart';
import 'package:visionalign/pages/instruction_pencil.dart';
import 'package:visionalign/pages/instruction_pursuit.dart';
import 'package:visionalign/pages/instruction_saccadia.dart';
import 'package:visionalign/pages/look_page.dart';
import 'package:visionalign/pages/penciltrack.dart';
import 'package:visionalign/pages/pursuittrack.dart';
import 'package:visionalign/pages/register.dart';
import 'package:visionalign/pages/result.dart';
import 'package:visionalign/pages/select.dart';
import 'package:visionalign/pages/selfinfo.dart';
import 'package:visionalign/pages/start_page.dart';
import 'package:visionalign/pages/stat.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // EyeDID init (configured via --dart-define-from-file=.env.json)
  if (AppEnv.eyedidLicenseKey.isNotEmpty) {
    final ok = await EyeDIDService().init(licenseKey: AppEnv.eyedidLicenseKey);
    if (!ok) debugPrint('EyeDID initialisation failed');
  }

  // Hive init
  final docsDir = await getApplicationDocumentsDirectory();
  Hive.init(docsDir.path);
  Hive.registerAdapter(AttemptAdapter());
  await Hive.openBox<Attempt>('pencil');
  await Hive.openBox<Attempt>('saccadic');
  await Hive.openBox<Attempt>('pursuit');
  await Hive.openBox<Attempt>('look');

  // Firebase init
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'Mitr'),
      home: StartPage(),
      routes: {
        '/Hirsche': (_) => HirschbergPage(),
        '/IGameslash': (_) => InstructionSlash(),
        '/HubPage': (_) => HomePage(),
        '/StartPage': (_) => StartPage(),
        '/IPencil': (_) => InstructionPencil(),
        '/IPursuit': (_) => InstructionPursuit(),
        '/PursuitTrack': (_) => PursuitTrack(),
        '/ISaccadia': (_) => InstructionSaccadia(),
        '/SaccadiaTrack': (_) => SaccadiaTrack(),
        '/PencilTrack': (_) => PencilTrack(),
        '/Select': (_) => Select(),
        '/Register': (_) => Register(),
        '/IGamepursuit': (_) => InstructionGamePursuit(),
        '/Selfinfo': (_) => Selfinfo(),
        '/Result': (_) => ResultPage(),
        '/Stat': (_) => StatsPage(),
        '/ILook': (_) => InstructionLook(),
        '/Gamelight': (_) => Gamelight(),
        '/Gamepursuit': (_) => Gamepursuit(),
        '/Gameslash': (_) => Gameslash(),
        '/Look': (_) => LookPage(),
        '/Findcon': (_) => Findcon(),
        '/EyeCalib': (_) => CalibrationPage(),
      },
    );
  }
}
