import 'package:flutter/material.dart';

import '../data/defect_info.dart';
import '../theme.dart';
import '../widgets/defect_info_view.dart';
import '../widgets/detection_painter.dart';

class DefectGuideScreen extends StatelessWidget {
  final int? initialClassId;
  const DefectGuideScreen({super.key, this.initialClassId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Panduan Cacat PCB')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'Enam jenis cacat yang dikenali model, lengkap dengan penyebab, '
              'dampak, dan saran perbaikannya.',
              style: TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 16),
            ...List.generate(kDefectInfo.length, (i) {
              final info = kDefectInfo[i];
              final c = classColor(i);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Panel(
                  padding: EdgeInsets.zero,
                  child: Theme(
                    data: Theme.of(context)
                        .copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      initiallyExpanded: i == initialClassId,
                      tilePadding: const EdgeInsets.symmetric(horizontal: 16),
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      leading: Container(
                        width: 14,
                        height: 14,
                        decoration:
                            BoxDecoration(color: c, shape: BoxShape.circle),
                      ),
                      title: Text(info.name,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(info.subtitle,
                          style: const TextStyle(
                              color: AppColors.muted, fontSize: 12)),
                      children: [DefectInfoBody(info: info, showPhoto: true)],
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}