import 'package:flutter/material.dart';

import '../data/defect_info.dart';
import '../theme.dart';

class RiskChip extends StatelessWidget {
  final Risk risk;
  const RiskChip(this.risk, {super.key});

  @override
  Widget build(BuildContext context) {
    final c = risk.color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c),
      ),
      child: Text('Risiko ${risk.label}',
          style: TextStyle(color: c, fontSize: 11, fontWeight: FontWeight.w700)),
    );
  }
}

/// Foto contoh cacat. Taruh file di assets/defects/<key>.jpg atau .png
class DefectPhoto extends StatelessWidget {
  final DefectInfo info;
  final double height;
  const DefectPhoto({super.key, required this.info, this.height = 170});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: Image.asset(
          'assets/defects/${info.key}.jpg',
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Image.asset(
            'assets/defects/${info.key}.png',
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const _PhotoPlaceholder(),
          ),
        ),
      ),
    );
  }
}

class _PhotoPlaceholder extends StatelessWidget {
  const _PhotoPlaceholder();
  @override
  Widget build(BuildContext context) => Container(
        color: AppColors.bg,
        alignment: Alignment.center,
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add_photo_alternate_outlined,
                color: AppColors.muted, size: 36),
            SizedBox(height: 6),
            Text('Foto contoh belum ditambahkan',
                style: TextStyle(color: AppColors.muted, fontSize: 12)),
          ],
        ),
      );
}

class DefectInfoBody extends StatelessWidget {
  final DefectInfo info;
  final bool showPhoto;
  const DefectInfoBody({super.key, required this.info, this.showPhoto = false});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showPhoto) ...[
          DefectPhoto(info: info),
          const SizedBox(height: 12),
        ],
        Text(info.description, style: const TextStyle(height: 1.4)),
        const SizedBox(height: 10),
        Row(children: [RiskChip(info.risk)]),
        const SizedBox(height: 6),
        Text(info.riskNote,
            style: const TextStyle(color: AppColors.muted, fontSize: 12)),
        _Section(title: 'Penyebab umum', icon: Icons.search, items: info.causes),
        _Section(
            title: 'Dampak',
            icon: Icons.warning_amber_rounded,
            items: info.impacts),
        _Section(
            title: 'Saran perbaikan',
            icon: Icons.build_outlined,
            items: info.repairs,
            numbered: true),
        _Section(
            title: 'Pencegahan',
            icon: Icons.shield_outlined,
            items: info.prevention),
        const SizedBox(height: 12),
        const Text(kRepairDisclaimer,
            style: TextStyle(color: AppColors.muted, fontSize: 11, height: 1.4)),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<String> items;
  final bool numbered;
  const _Section({
    required this.title,
    required this.icon,
    required this.items,
    this.numbered = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, size: 18, color: AppColors.teal),
            const SizedBox(width: 8),
            Text(title,
                style: const TextStyle(
                    fontWeight: FontWeight.w700, color: AppColors.teal)),
          ]),
          const SizedBox(height: 8),
          ...List.generate(items.length, (i) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 22,
                    child: Text(numbered ? '${i + 1}.' : '•',
                        style: const TextStyle(color: AppColors.mint)),
                  ),
                  Expanded(
                    child: Text(items[i],
                        style: const TextStyle(height: 1.4, fontSize: 13.5)),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}