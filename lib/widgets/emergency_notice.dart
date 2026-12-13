import 'package:flutter/material.dart';

/// Peringatan bahwa konsultasi teks bukan untuk keadaan darurat.
class EmergencyNotice extends StatelessWidget {
  const EmergencyNotice({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.emergency_outlined, color: scheme.onErrorContainer),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Konsultasi ini bukan untuk keadaan darurat. Jika terjadi efek '
              'samping berat, sesak napas, kejang, pingsan, atau dugaan '
              'overdosis, segera hubungi 112 atau datang ke IGD terdekat.',
              style: TextStyle(color: scheme.onErrorContainer),
            ),
          ),
        ],
      ),
    );
  }
}