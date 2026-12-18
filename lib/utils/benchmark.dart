import 'dart:math';

Future<void> benchmark({
  required Future<void> Function() preprocess,
  required Future<void> Function() infer,
  required Future<void> Function() postprocess,
  int runs = 30,
}) async {
  final pre = <int>[], inf = <int>[], post = <int>[], total = <int>[];
  for (var i = 0; i < runs + 1; i++) {
    final sw = Stopwatch()..start();
    await preprocess();
    final t1 = sw.elapsedMicroseconds;
    await infer();
    final t2 = sw.elapsedMicroseconds;
    await postprocess();
    final t3 = sw.elapsedMicroseconds;
    if (i == 0) continue; // warm-up dibuang
    pre.add(t1);
    inf.add(t2 - t1);
    post.add(t3 - t2);
    total.add(t3);
  }
  String stat(List<int> v) {
    final ms = v.map((e) => e / 1000).toList();
    final avg = ms.reduce((a, b) => a + b) / ms.length;
    return 'avg ${avg.toStringAsFixed(1)} | min ${ms.reduce(min).toStringAsFixed(1)} | max ${ms.reduce(max).toStringAsFixed(1)} ms';
  }
  print('Preprocess : ${stat(pre)}');
  print('Inference  : ${stat(inf)}');
  print('Postprocess: ${stat(post)}');
  print('TOTAL      : ${stat(total)}');
  final avgTotal = total.reduce((a, b) => a + b) / total.length / 1000;
  print('FPS        : ${(1000 / avgTotal).toStringAsFixed(1)}');
}