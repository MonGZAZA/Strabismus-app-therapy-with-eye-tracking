import 'package:flutter/material.dart';

class InstructionSimple extends StatelessWidget {
  final String instructions = '''วิธีการฝึก
วางโทรศัพย์โดยยืดแขนออกประมาณ 30–50 cm.จากดวงตา ยึดหัวให้นิ่งตรงแล้วจ้องไปที่วัตถุ โดยใช้เฉพาะการเคลื่อนไหวของดวงตาในการมอง วัตถุจะมีการเคลื่อนที่จากความเร็วที่ช้าไปไว ซึ่งจะเริ่มจากการเคลื่อนในแนวซ้าย-ขวา แล้วค่อย ๆ เปลี่ยนไปในแนวบน-ล่าง โดยคุณต้องพยายามควบคุมการเคลื่อนไหวของดวงตาให้สม่ำเสมอและหลีกเลี่ยงการเลื่อนหัวไม่ให้มากเกินไป

ระยะเวลาและความถี่
 • ระยะเวลาเริ่มต้น:
ฝึกประมาณ 5–10 นาทีต่อเซสชั่น และทำซ้ำได้ 2–3 ครั้งต่อวัน

ข้อควรระวัง
 • อย่าฝึกจนรู้สึกไม่สบายที่บริเวณดวงตา
 • หากมีอาการปวดหรือแสบตา ควรลดจำนวนครั้งหรือหยุดพัก
 • ควรปฏิบัติตามคำแนะนำจากผู้เชี่ยวชาญด้านสายตา''';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Instructions - Saccadia'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      extendBodyBehindAppBar: true, // So background goes behind the AppBar
      body: Stack(
        children: [
          // === Background image ===
          Positioned.fill(
            child: Image.asset(
              'assets/images/strabismus2.png', // Use your actual background image path
              fit: BoxFit.cover,
            ),
          ),

          // === Foreground content ===
          Padding(
            padding: const EdgeInsets.fromLTRB(16, kToolbarHeight + 100, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Instruction text panel
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .8),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: .1),
                        blurRadius: 10,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Text(
                    instructions,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14.5,
                      color: Colors.black,
                      fontFamily: 'Poppins',
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // Continue button
                ElevatedButton(
                  onPressed: () {
//                    Navigator.pushNamed(context, '/Saccadia');
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color.fromARGB(233, 128, 168, 193),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    'Continue',
                    style: TextStyle(fontFamily: 'Poppins', fontSize: 16),
                  ),
                ),

                const SizedBox(height: 12),

                // New additional button
                ElevatedButton(
                  onPressed: () {
                    Navigator.pushNamed(context, '/Saccadia');
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Color.fromARGB(233, 159, 182, 196),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    'Continue without Eyetracking',
                    style: TextStyle(fontFamily: 'Poppins', fontSize: 16),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
