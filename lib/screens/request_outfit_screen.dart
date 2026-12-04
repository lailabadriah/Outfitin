import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/clothing_item.dart';
import '../providers/clothing_provider.dart';
import '../services/gemini_service.dart';
import 'outfit_result_screen.dart';

class RequestOutfitScreen extends ConsumerStatefulWidget {
  const RequestOutfitScreen({super.key});

  @override
  ConsumerState<RequestOutfitScreen> createState() =>
      _RequestOutfitScreenState();
}

class _RequestOutfitScreenState extends ConsumerState<RequestOutfitScreen> {
  String _acara = 'kuliah';
  String _gaya = 'casual';
  String _cuaca = 'panas';
  final _catatan = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _catatan.dispose();
    super.dispose();
  }

  Future<void> _requestOutfit() async {
    final clothingState = ref.read(clothingProvider);
    final List<ClothingItem> clothing = switch (clothingState) {
      AsyncData(:final value) => value,
      _ => const <ClothingItem>[],
    };

    if (clothing.length < 3) {
      setState(
        () => _error =
            'Lemarmu baru ada ${clothing.length} baju. Tambahkan minimal 3 baju dulu agar rekomendasi bisa dibuat.',
      );
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final result = await GeminiService().recommendOutfits(
        clothing,
        _acara,
        _gaya,
        _cuaca,
        _catatan.text.trim(),
        const [],
      );

      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => OutfitResultScreen(
            rawOutfits: result['outfit'] is List
                ? result['outfit'] as List
                : const [],
            shoppingSuggestion: result['saran_belanja']?.toString() ?? '',
          ),
        ),
      );
    } on GeminiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Terjadi kendala saat membuat outfit. Coba lagi sebentar.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Minta Outfit')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Siap untuk tampil maksimal?',
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text('Isi acara dan suasana hari ini.'),
          const SizedBox(height: 24),
          DropdownButtonFormField<String>(
            initialValue: _acara,
            decoration: const InputDecoration(labelText: 'Acara'),
            items:
                const [
                      'kuliah',
                      'kerja',
                      'nongkrong',
                      'kondangan',
                      'olahraga',
                      'date',
                    ]
                    .map(
                      (value) =>
                          DropdownMenuItem(value: value, child: Text(value)),
                    )
                    .toList(),
            onChanged: (value) => setState(() => _acara = value!),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _gaya,
            decoration: const InputDecoration(labelText: 'Gaya'),
            items: const ['casual', 'formal', 'sporty', 'streetwear', 'elegan']
                .map(
                  (value) => DropdownMenuItem(value: value, child: Text(value)),
                )
                .toList(),
            onChanged: (value) => setState(() => _gaya = value!),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _cuaca,
            decoration: const InputDecoration(labelText: 'Cuaca'),
            items: const ['panas', 'sejuk', 'dingin', 'hujan']
                .map(
                  (value) => DropdownMenuItem(value: value, child: Text(value)),
                )
                .toList(),
            onChanged: (value) => setState(() => _cuaca = value!),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _catatan,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Catatan bebas',
              hintText: 'Contoh: pakai warna lembut, jangan terlalu formal',
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.errorContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.cloud_off,
                    color: Theme.of(context).colorScheme.onErrorContainer,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onErrorContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: _loading ? null : _requestOutfit,
            icon: _loading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.auto_awesome),
            label: Text(
              _loading ? 'AI sedang memilih...' : 'Cek 3 Pilihan Outfit',
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: _loading ? null : _requestOutfit,
              child: const Text('Coba lagi'),
            ),
          ],
        ],
      ),
    );
  }
}
