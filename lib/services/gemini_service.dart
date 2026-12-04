import 'dart:convert';
import 'dart:io';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;

import '../config/app_config.dart';
import '../models/clothing_item.dart';

class GeminiException implements Exception {
  final String message;
  const GeminiException(this.message);

  @override
  String toString() => message;
}

class GeminiService {
  Future<ClothingItem> analyzeClothing(File photo) async {
    try {
      final apiKey = dotenv.env[AppConfig.geminiApiKeyName]?.trim() ?? '';
      if (apiKey.isEmpty || apiKey.startsWith('ISI_API_KEY')) {
        throw const GeminiException('API key Gemini belum diatur di file .env');
      }

      final bytes = await photo.readAsBytes();
      final decoded = img.decodeImage(bytes);
      if (decoded == null) {
        throw const GeminiException(
          'Foto tidak bisa dibaca. Coba pilih foto lain.',
        );
      }

      final resized = img.copyResize(
        decoded,
        width: decoded.width >= decoded.height ? 1024 : null,
        height: decoded.height > decoded.width ? 1024 : null,
      );
      final jpg = img.encodeJpg(resized, quality: 82);

      const prompt =
          'Kamu adalah asisten fashion yang menganalisis foto pakaian. '
          'Lihat foto baju ini dan balas HANYA dengan JSON valid, tanpa teks tambahan, tanpa markdown. '
          'Format: {nama, kategori (atasan|bawahan|outer|dress|sepatu|aksesoris), jenis, warna_utama, '
          'warna_pendukung (array), motif (polos|garis|kotak|bunga|grafis|lainnya), bahan_perkiraan, '
          'gaya (array), formalitas (1-5), cocok_cuaca (array: panas|sejuk|dingin|hujan), '
          'cocok_acara (array), catatan (satu kalimat tips memadukan)}. '
          'Jika foto bukan pakaian atau buram, balas {"error": "foto tidak jelas, coba foto ulang"}.';

      final response = await http
          .post(
            Uri.parse(
              'https://generativelanguage.googleapis.com/v1beta/models/${AppConfig.geminiModel}:generateContent?key=$apiKey',
            ),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'contents': [
                {
                  'parts': [
                    {'text': prompt},
                    {
                      'inline_data': {
                        'mime_type': 'image/jpeg',
                        'data': base64Encode(jpg),
                      },
                    },
                  ],
                },
              ],
              'generationConfig': {
                'temperature': 0.3,
                'responseMimeType': 'application/json',
              },
            }),
          )
          .timeout(const Duration(seconds: 45));

      if (response.statusCode == 429) {
        throw const GeminiException(
          'Kuota Gemini habis atau terlalu banyak permintaan. Coba lagi nanti.',
        );
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw GeminiException(
          'Gemini belum bisa dihubungi (${response.statusCode}). Coba lagi sebentar.',
        );
      }

      final root = jsonDecode(response.body) as Map<String, dynamic>;
      final candidates = root['candidates'] as List<dynamic>?;
      if (candidates == null || candidates.isEmpty) {
        throw const GeminiException(
          'AI tidak menghasilkan jawaban. Coba foto lain.',
        );
      }
      final content = candidates.first['content'] as Map<String, dynamic>?;
      final parts = content?['parts'] as List<dynamic>?;
      final text = parts?.first['text'] as String?;
      if (text == null || text.trim().isEmpty) {
        throw const GeminiException('Respons AI kosong. Coba lagi.');
      }

      final jsonText = _stripCodeFence(text);
      final data = jsonDecode(jsonText) as Map<String, dynamic>;
      if (data['error'] != null) {
        throw GeminiException(data['error'].toString());
      }

      String textValue(String key, {String fallback = ''}) {
        final value = data[key];
        return value is String && value.trim().isNotEmpty
            ? value.trim()
            : fallback;
      }

      List<String> listValue(String key) {
        final value = data[key];
        if (value is! List) return [];
        return value.map((item) => item.toString()).toList();
      }

      final kategori = textValue('kategori', fallback: 'atasan');
      final kategoriValid =
          const [
            'atasan',
            'bawahan',
            'outer',
            'dress',
            'sepatu',
            'aksesoris',
          ].contains(kategori)
          ? kategori
          : 'atasan';

      final formalitasValue = data['formalitas'];
      final formalitas = formalitasValue is int
          ? formalitasValue.clamp(1, 5)
          : int.tryParse(formalitasValue?.toString() ?? '')?.clamp(1, 5) ?? 3;

      return ClothingItem(
        nama: textValue('nama', fallback: 'Baju baru'),
        kategori: kategoriValid,
        jenis: textValue('jenis', fallback: kategoriValid),
        warnaUtama: textValue('warna_utama', fallback: 'Netral'),
        warnaPendukung: listValue('warna_pendukung'),
        motif: textValue('motif', fallback: 'lainnya'),
        bahanPerkiraan: textValue(
          'bahan_perkiraan',
          fallback: 'Tidak diketahui',
        ),
        gaya: listValue('gaya'),
        formalitas: formalitas,
        cocokCuaca: listValue('cocok_cuaca'),
        cocokAcara: listValue('cocok_acara'),
        catatan: textValue(
          'catatan',
          fallback: 'Periksa kembali hasil analisis sebelum disimpan.',
        ),
        pathFoto: photo.path,
        dibuatPada: DateTime.now(),
      );
    } on GeminiException {
      rethrow;
    } on SocketException {
      throw const GeminiException(
        'Tidak ada koneksi internet. Periksa koneksi, lalu coba lagi.',
      );
    } on FormatException {
      throw const GeminiException(
        'Respons AI bukan JSON yang valid. Silakan coba lagi.',
      );
    } catch (_) {
      throw const GeminiException(
        'Terjadi kendala saat menganalisis foto. Coba lagi.',
      );
    }
  }

  Future<Map<String, dynamic>> recommendOutfits(
    List<ClothingItem> daftarBaju,
    String acara,
    String gaya,
    String cuaca,
    String catatan,
    List<String> riwayat,
  ) async {
    try {
      final apiKey = dotenv.env[AppConfig.geminiApiKeyName]?.trim() ?? '';
      if (apiKey.isEmpty || apiKey.startsWith('ISI_API_KEY')) {
        throw const GeminiException('API key Gemini belum diatur di file .env');
      }

      final daftarJson = jsonEncode(
        daftarBaju.map((item) => item.toJsonForGemini()).toList(),
      );

      final prompt =
          'Kamu adalah stylist pribadi yang ramah dan jujur. '
          'DAFTAR BAJU USER: $daftarJson. '
          'PERMINTAAN: acara=$acara, gaya=$gaya, cuaca=$cuaca, catatan=$catatan, '
          'outfit yang baru dipakai (hindari)=$riwayat. '
          'ATURAN: 1) Pilih HANYA dari id yang ada di daftar, jangan mengarang baju. '
          '2) Satu outfit minimal 1 atasan + 1 bawahan (atau 1 dress), plus sepatu jika ada. '
          '3) Perhatikan keserasian warna, motif tidak terlalu ramai, dan formalitas. '
          '4) Sesuaikan dengan cuaca. 5) Beri 3 pilihan outfit berbeda. '
          '6) Jika tidak ada baju yang cocok, bilang jujur dan sarankan apa yang kurang. '
          'Balas HANYA JSON valid: {outfit: [{judul, item_ids (array), alasan (1-2 kalimat santai), tips}], saran_belanja}.';

      final response = await http
          .post(
            Uri.parse(
              'https://generativelanguage.googleapis.com/v1beta/models/${AppConfig.geminiModel}:generateContent?key=$apiKey',
            ),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'contents': [
                {
                  'parts': [
                    {'text': prompt},
                  ],
                },
              ],
              'generationConfig': {
                'temperature': 0.7,
                'responseMimeType': 'application/json',
              },
            }),
          )
          .timeout(const Duration(seconds: 45));

      if (response.statusCode == 429) {
        throw const GeminiException(
          'Kuota Gemini habis atau terlalu banyak permintaan. Coba lagi nanti.',
        );
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw GeminiException(
          'Gemini belum bisa dihubungi (${response.statusCode}). Coba lagi sebentar.',
        );
      }

      final root = jsonDecode(response.body) as Map<String, dynamic>;
      final candidates = root['candidates'] as List<dynamic>?;
      if (candidates == null || candidates.isEmpty) {
        throw const GeminiException(
          'AI tidak menghasilkan rekomendasi. Coba lagi.',
        );
      }

      final content = candidates.first['content'] as Map<String, dynamic>?;
      final parts = content?['parts'] as List<dynamic>?;
      final text = parts?.first['text'] as String?;
      if (text == null || text.trim().isEmpty) {
        throw const GeminiException('Respons AI kosong. Coba lagi.');
      }

      final data = jsonDecode(_stripCodeFence(text));
      if (data is! Map<String, dynamic>) {
        throw const GeminiException(
          'Format rekomendasi tidak dikenali. Coba lagi.',
        );
      }

      final outfits = data['outfit'];
      if (outfits is! List) {
        throw const GeminiException(
          'AI tidak memberikan pilihan outfit. Coba lagi.',
        );
      }

      return {
        'outfit': outfits,
        'saran_belanja': data['saran_belanja']?.toString() ?? '',
      };
    } on GeminiException {
      rethrow;
    } on SocketException {
      throw const GeminiException(
        'Tidak ada koneksi internet. Periksa koneksi, lalu coba lagi.',
      );
    } on FormatException {
      throw const GeminiException(
        'Respons AI bukan JSON yang valid. Silakan coba lagi.',
      );
    } catch (_) {
      throw const GeminiException(
        'Terjadi kendala saat membuat rekomendasi. Coba lagi.',
      );
    }
  }

  String _stripCodeFence(String text) {
    var result = text.trim();
    if (result.startsWith('```')) {
      final firstLine = result.indexOf('\n');
      if (firstLine >= 0) result = result.substring(firstLine + 1);
      if (result.endsWith('```')) {
        result = result.substring(0, result.length - 3);
      }
    }
    return result.trim();
  }
}
