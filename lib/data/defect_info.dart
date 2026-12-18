import 'package:flutter/material.dart';

enum Risk { sedang, tinggi }

extension RiskX on Risk {
  String get label => this == Risk.tinggi ? 'Tinggi' : 'Sedang';
  Color get color =>
      this == Risk.tinggi ? const Color(0xFFFF5C6C) : const Color(0xFFFFC107);
}

class DefectInfo {
  final int classId;

  /// Dipakai juga sebagai nama file foto: assets/defects/<key>.jpg|png
  final String key;
  final String name;
  final String subtitle;
  final String description;
  final Risk risk;
  final String riskNote;
  final List<String> causes;
  final List<String> impacts;
  final List<String> repairs;
  final List<String> prevention;

  const DefectInfo({
    required this.classId,
    required this.key,
    required this.name,
    required this.subtitle,
    required this.description,
    required this.risk,
    required this.riskNote,
    required this.causes,
    required this.impacts,
    required this.repairs,
    required this.prevention,
  });
}

const String kRepairDisclaimer =
    'Saran bersifat panduan umum. Ikuti standar QC/IPC (mis. IPC-A-600) dan '
    'prosedur internal. Gunakan magnifier dan proteksi ESD, matikan daya sebelum '
    'memeriksa. Untuk produk berkeandalan tinggi (medis, otomotif, dsb.) '
    'perbaikan manual umumnya tidak dianjurkan.';

const List<DefectInfo> kDefectInfo = [
  DefectInfo(
    classId: 0,
    key: 'mouse_bite',
    name: 'Mouse Bite',
    subtitle: 'Takik kecil pada tepi jalur / papan',
    description:
        'Lekukan kecil seperti bekas gigitan tikus pada tepi jalur tembaga atau '
        'tepi papan PCB. Biasanya terlihat sebagai tepi yang bergerigi.',
    risk: Risk.sedang,
    riskNote:
        'Naik ke tinggi bila takikan sudah memakan sebagian besar lebar jalur.',
    causes: [
      'Etching tidak rata atau over-etching di tepi jalur',
      'Sisa tab breakaway / proses depaneling dan routing yang kasar',
      'Tekanan mekanis saat handling atau pemotongan papan',
      'Cacat pada photoresist atau film pola',
    ],
    impacts: [
      'Lebar efektif jalur berkurang: hambatan naik, kapasitas arus turun',
      'Titik lemah yang bisa putus (open circuit) karena getaran atau panas',
      'Pada tepi papan: risiko retak dan delaminasi',
    ],
    repairs: [
      'Ukur kedalaman takikan terhadap lebar jalur. Bila masih dalam toleransi QC/IPC, papan bisa diterima.',
      'Haluskan tepi bergerigi dengan kikir halus atau amplas 600+ di bawah magnifier, jangan sampai memperdalam.',
      'Takikan pada jalur: perkuat dengan solder tipis atau pasta/tinta konduktif, lalu cek kontinuitas.',
      'Bila takikan memotong sebagian besar lebar jalur, tambahkan kawat jumper atau tolak papan (reject).',
    ],
    prevention: [
      'Kalibrasi proses etching secara berkala',
      'Gunakan mata router tajam dan parameter depaneling yang tepat',
    ],
  ),
  DefectInfo(
    classId: 1,
    key: 'spur',
    name: 'Spur',
    subtitle: 'Tonjolan tembaga dari sisi jalur',
    description:
        'Tonjolan atau duri tembaga kecil yang mencuat dari sisi jalur ke arah luar.',
    risk: Risk.sedang,
    riskNote: 'Naik ke tinggi bila tonjolan hampir menyentuh jalur lain.',
    causes: [
      'Etching tidak sempurna meninggalkan sisa tembaga',
      'Cacat photoresist atau debu/partikel pada film saat exposure',
      'Goresan pada resist sebelum etching',
    ],
    impacts: [
      'Jarak antar jalur (clearance) berkurang sehingga berisiko short',
      'Gangguan sinyal (crosstalk/EMI) pada sinyal frekuensi tinggi',
      'Dapat menembus solder mask dan memicu korosi',
    ],
    repairs: [
      'Pangkas duri dengan scalpel/hobby knife tajam di bawah magnifier, searah jalur.',
      'Haluskan sisa dengan kikir halus, bersihkan serpihan dengan isopropyl alcohol.',
      'Ukur ulang clearance antar jalur setelah perbaikan.',
      'Oleskan solder mask/lacquer pelindung bila tembaga terbuka akibat perbaikan.',
    ],
    prevention: [
      'Jaga kebersihan film dan ruang exposure',
      'Optimalkan waktu dan konsentrasi etching',
    ],
  ),
  DefectInfo(
    classId: 2,
    key: 'missing_hole',
    name: 'Missing Hole',
    subtitle: 'Lubang bor yang seharusnya ada tidak terbentuk',
    description:
        'Lubang (via atau lubang komponen through-hole) yang ada pada desain '
        'tidak terbentuk pada papan.',
    risk: Risk.tinggi,
    riskNote: 'Papan tidak bisa berfungsi sesuai desain tanpa lubang tersebut.',
    causes: [
      'Mata bor patah atau terlewat saat proses pengeboran',
      'Kesalahan file drill atau program CNC',
      'Panel tidak terpasang tepat (misregistration)',
    ],
    impacts: [
      'Komponen through-hole tidak bisa dipasang',
      'Via hilang berarti koneksi antar layer terputus',
      'Fungsi rangkaian tidak sesuai desain',
    ],
    repairs: [
      'Cocokkan dengan gambar desain/Gerber untuk memastikan lokasi dan diameter lubang.',
      'Bor manual dengan mata bor ukuran tepat, tegak lurus dan tepat di tengah pad (gunakan center punch).',
      'Untuk via: setelah dibor, sambung antar layer dengan via wire/rivet lalu uji kontinuitas.',
      'Bila pad rusak atau banyak lubang hilang, tolak papan (reject).',
    ],
    prevention: [
      'Verifikasi file drill sebelum produksi',
      'Cek kondisi mata bor dan lakukan inspeksi lubang setelah drilling',
    ],
  ),
  DefectInfo(
    classId: 3,
    key: 'short',
    name: 'Short',
    subtitle: 'Hubungan konduktif yang tidak diinginkan',
    description:
        'Dua jalur atau pad yang seharusnya terpisah terhubung oleh tembaga '
        'atau material konduktif lain.',
    risk: Risk.tinggi,
    riskNote:
        'Bisa merusak komponen dan catu daya saat papan dinyalakan. Uji dulu sebelum diberi daya.',
    causes: [
      'Under-etching: tembaga tidak terkikis sempurna',
      'Solder bridge atau sisa solder paste',
      'Partikel konduktif / serpihan tembaga',
      'Goresan atau cacat pada solder mask',
    ],
    impacts: [
      'Arus berlebih: komponen panas atau rusak',
      'Rangkaian tidak berfungsi atau berperilaku tidak menentu',
      'Risiko kerusakan catu daya dan panas berlebih',
    ],
    repairs: [
      'Matikan dan lepas sumber daya sebelum memeriksa.',
      'Jembatan tembaga: kerik/potong celah dengan scalpel di bawah magnifier sampai terputus bersih.',
      'Solder bridge: beri flux, lalu serap dengan solder wick atau desoldering pump.',
      'Bersihkan dengan isopropyl alcohol, uji dengan multimeter (mode kontinuitas) sebelum dinyalakan.',
      'Periksa jalur di sekitarnya untuk cacat serupa.',
    ],
    prevention: [
      'Kontrol proses etching dan inspeksi AOI setelah etching',
      'Jaga kebersihan area produksi dari serpihan konduktif',
    ],
  ),
  DefectInfo(
    classId: 4,
    key: 'open_circuit',
    name: 'Open Circuit',
    subtitle: 'Jalur tembaga terputus',
    description:
        'Jalur konduktif terputus sehingga arus atau sinyal tidak dapat mengalir.',
    risk: Risk.tinggi,
    riskNote: 'Rangkaian mati atau intermiten pada jalur yang terputus.',
    causes: [
      'Over-etching sehingga jalur terkikis terlalu tipis',
      'Goresan atau kerusakan mekanis',
      'Debu atau cacat pada film photomask',
      'Retak akibat stres termal atau lenturan papan',
    ],
    impacts: [
      'Sinyal atau daya tidak sampai ke tujuan',
      'Perangkat mati atau bekerja intermiten',
      'Sulit dilacak bila putusnya sangat halus',
    ],
    repairs: [
      'Pastikan putusnya dengan multimeter (kontinuitas) di kedua ujung jalur.',
      'Kerik solder mask di kedua ujung putusan, jembatani dengan solder dan kawat tipis (mis. 30 AWG) atau pasta/tinta konduktif.',
      'Amankan jumper agar tidak bergerak, lalu uji ulang kontinuitas.',
      'Untuk jalur daya besar atau sinyal kecepatan tinggi, perbaikan manual kurang andal: pertimbangkan reject.',
    ],
    prevention: [
      'Batasi waktu etching dan monitor lebar jalur',
      'Hindari goresan saat handling dan pengemasan',
    ],
  ),
  DefectInfo(
    classId: 5,
    key: 'spurious_copper',
    name: 'Spurious Copper',
    subtitle: 'Sisa tembaga berlebih',
    description:
        'Sisa tembaga yang tidak seharusnya ada, berupa bercak atau pulau '
        'tembaga di area yang seharusnya kosong.',
    risk: Risk.sedang,
    riskNote: 'Naik ke tinggi bila sisa tembaga menyentuh atau dekat jalur lain.',
    causes: [
      'Etching tidak tuntas',
      'Cacat resist atau kontaminasi saat fotolitografi',
      'Partikel tembaga menempel selama produksi',
    ],
    impacts: [
      'Berpotensi membentuk short dengan jalur di sekitarnya',
      'Kebocoran arus dan noise, terutama pada rangkaian impedansi tinggi',
      'Dapat mengubah impedansi jalur',
    ],
    repairs: [
      'Cek apakah sisa tembaga menyentuh atau sangat dekat dengan jalur lain.',
      'Kerik atau iris tembaga sisa dengan scalpel sampai bersih.',
      'Bersihkan dengan isopropyl alcohol, lalu cek clearance ulang.',
      'Bila terisolasi total dan jauh dari jalur, bisa diterima sesuai standar QC internal.',
    ],
    prevention: [
      'Perketat kontrol proses etching dan stripping',
      'Terapkan inspeksi AOI pada tahap awal',
    ],
  ),
];