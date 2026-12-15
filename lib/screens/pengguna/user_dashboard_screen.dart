import 'package:flutter/material.dart';

import '../../models/user_role.dart';
import '../../widgets/dashboard_welcome.dart';
import '../../widgets/notifikasi_lonceng.dart';

class UserDashboardScreen extends StatelessWidget {
  const UserDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
    appBar: AppBar(
      title: const Text('Dashboard Pengguna'), // apoteker: 'Dashboard Apoteker'
      actions: const [NotifikasiLonceng()],
),
      body: const DashboardWelcome(role: UserRole.pengguna),
    );
  }
}