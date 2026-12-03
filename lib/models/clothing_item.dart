import 'dart:convert';

class ClothingItem {
  final int? id;
  final String nama;
  final String kategori;
  final String jenis;
  final String warnaUtama;
  final List<String> warnaPendukung;
  final String motif;
  final String bahanPerkiraan;
  final List<String> gaya;
  final int formalitas;
  final List<String> cocokCuaca;
  final List<String> cocokAcara;
  final String catatan;
  final String pathFoto;
  final DateTime dibuatPada;
  final DateTime? terakhirDipakai;

  const ClothingItem({
    this.id,
    required this.nama,
    required this.kategori,
    required this.jenis,
    required this.warnaUtama,
    required this.warnaPendukung,
    required this.motif,
    required this.bahanPerkiraan,
    required this.gaya,
    required this.formalitas,
    required this.cocokCuaca,
    required this.cocokAcara,
    required this.catatan,
    required this.pathFoto,
    required this.dibuatPada,
    this.terakhirDipakai,
  });

  ClothingItem copyWith({
    int? id,
    String? nama,
    String? kategori,
    String? jenis,
    String? warnaUtama,
    List<String>? warnaPendukung,
    String? motif,
    String? bahanPerkiraan,
    List<String>? gaya,
    int? formalitas,
    List<String>? cocokCuaca,
    List<String>? cocokAcara,
    String? catatan,
    String? pathFoto,
    DateTime? dibuatPada,
    DateTime? terakhirDipakai,
  }) {
    return ClothingItem(
      id: id ?? this.id,
      nama: nama ?? this.nama,
      kategori: kategori ?? this.kategori,
      jenis: jenis ?? this.jenis,
      warnaUtama: warnaUtama ?? this.warnaUtama,
      warnaPendukung: warnaPendukung ?? this.warnaPendukung,
      motif: motif ?? this.motif,
      bahanPerkiraan: bahanPerkiraan ?? this.bahanPerkiraan,
      gaya: gaya ?? this.gaya,
      formalitas: formalitas ?? this.formalitas,
      cocokCuaca: cocokCuaca ?? this.cocokCuaca,
      cocokAcara: cocokAcara ?? this.cocokAcara,
      catatan: catatan ?? this.catatan,
      pathFoto: pathFoto ?? this.pathFoto,
      dibuatPada: dibuatPada ?? this.dibuatPada,
      terakhirDipakai: terakhirDipakai ?? this.terakhirDipakai,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'nama': nama,
      'kategori': kategori,
      'jenis': jenis,
      'warna_utama': warnaUtama,
      'warna_pendukung': jsonEncode(warnaPendukung),
      'motif': motif,
      'bahan_perkiraan': bahanPerkiraan,
      'gaya': jsonEncode(gaya),
      'formalitas': formalitas,
      'cocok_cuaca': jsonEncode(cocokCuaca),
      'cocok_acara': jsonEncode(cocokAcara),
      'catatan': catatan,
      'path_foto': pathFoto,
      'dibuat_pada': dibuatPada.toIso8601String(),
      'terakhir_dipakai': terakhirDipakai?.toIso8601String(),
    };
  }

  factory ClothingItem.fromMap(Map<String, Object?> map) {
    List<String> decodeList(Object? value) {
      if (value is! String || value.isEmpty) return [];
      final decoded = jsonDecode(value);
      return decoded is List ? decoded.map((e) => e.toString()).toList() : [];
    }

    return ClothingItem(
      id: map['id'] as int?,
      nama: map['nama'] as String,
      kategori: map['kategori'] as String,
      jenis: map['jenis'] as String,
      warnaUtama: map['warna_utama'] as String,
      warnaPendukung: decodeList(map['warna_pendukung']),
      motif: map['motif'] as String,
      bahanPerkiraan: map['bahan_perkiraan'] as String,
      gaya: decodeList(map['gaya']),
      formalitas: map['formalitas'] as int,
      cocokCuaca: decodeList(map['cocok_cuaca']),
      cocokAcara: decodeList(map['cocok_acara']),
      catatan: map['catatan'] as String,
      pathFoto: map['path_foto'] as String,
      dibuatPada: DateTime.parse(map['dibuat_pada'] as String),
      terakhirDipakai: map['terakhir_dipakai'] == null
          ? null
          : DateTime.parse(map['terakhir_dipakai'] as String),
    );
  }

  Map<String, Object?> toJsonForGemini() => {
        'id': id,
        'nama': nama,
        'kategori': kategori,
        'jenis': jenis,
        'warna_utama': warnaUtama,
        'warna_pendukung': warnaPendukung,
        'motif': motif,
        'bahan_perkiraan': bahanPerkiraan,
        'gaya': gaya,
        'formalitas': formalitas,
        'cocok_cuaca': cocokCuaca,
        'cocok_acara': cocokAcara,
        'catatan': catatan,
      };
}
