import 'package:flutter/material.dart';

import '../../models/user_role.dart';
import '../../widgets/dashboard_welcome.dart';
import '../../widgets/notifikasi_lonceng.dart';
import '../../widgets/pesanan_saya_card.dart';

class UserDashboardScreen extends StatelessWidget {
  const UserDashboardScreen({super.key});

 @override
Widget build(BuildContext context) {
  return Scaffold(
    appBar: AppBar(
      title: const Text('Dashboard Pengguna'),
      actions: const [NotifikasiLonceng()],
    ),
    body: const Column(
      children: [
        PesananSayaCard(),
        Expanded(child: DashboardWelcome(role: UserRole.pengguna)),
      ],
    ),
  );
}
}