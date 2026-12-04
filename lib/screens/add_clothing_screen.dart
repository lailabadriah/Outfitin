import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/clothing_item.dart';
import '../providers/clothing_provider.dart';
import '../services/gemini_service.dart';

class AddClothingScreen extends ConsumerStatefulWidget {
  final ClothingItem? item;
  const AddClothingScreen({super.key, this.item});

  @override
  ConsumerState<AddClothingScreen> createState() => _AddClothingScreenState();
}

class _AddClothingScreenState extends ConsumerState<AddClothingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nama = TextEditingController();
  final _jenis = TextEditingController();
  final _warnaUtama = TextEditingController();
  final _motif = TextEditingController();
  final _bahan = TextEditingController();
  final _catatan = TextEditingController();
  String _kategori = 'atasan';
  int _formalitas = 3;
  String? _pathFoto;
  bool _analyzing = false;
  List<String> _warnaPendukung = [];
  List<String> _gaya = [];
  List<String> _cocokCuaca = [];
  List<String> _cocokAcara = [];

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    if (item != null) {
      _nama.text = item.nama;
      _jenis.text = item.jenis;
      _warnaUtama.text = item.warnaUtama;
      _motif.text = item.motif;
      _bahan.text = item.bahanPerkiraan;
      _catatan.text = item.catatan;
      _kategori = item.kategori;
      _formalitas = item.formalitas;
      _pathFoto = item.pathFoto;
      _warnaPendukung = List<String>.from(item.warnaPendukung);
      _gaya = List<String>.from(item.gaya);
      _cocokCuaca = List<String>.from(item.cocokCuaca);
      _cocokAcara = List<String>.from(item.cocokAcara);
    }
  }

  @override
  void dispose() {
    _nama.dispose();
    _jenis.dispose();
    _warnaUtama.dispose();
    _motif.dispose();
    _bahan.dispose();
    _catatan.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    if (widget.item != null) {
      final image = await ImagePicker().pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1024,
      );
      if (image != null) setState(() => _pathFoto = image.path);
      return;
    }

    final image = await ImagePicker().pickImage(
      source: source,
      imageQuality: 85,
      maxWidth: 1024,
    );
    if (image == null) return;

    setState(() {
      _pathFoto = image.path;
      _analyzing = true;
    });

    try {
      final result = await GeminiService().analyzeClothing(File(image.path));
      if (!mounted) return;

      setState(() {
        _nama.text = result.nama;
        _kategori = result.kategori;
        _jenis.text = result.jenis;
        _warnaUtama.text = result.warnaUtama;
        _motif.text = result.motif;
        _bahan.text = result.bahanPerkiraan;
        _formalitas = result.formalitas;
        _catatan.text = result.catatan;
        _warnaPendukung = result.warnaPendukung;
        _gaya = result.gaya;
        _cocokCuaca = result.cocokCuaca;
        _cocokAcara = result.cocokAcara;
      });

      final directory = await getApplicationDocumentsDirectory();
      final target = p.join(
        directory.path,
        'baju_${DateTime.now().millisecondsSinceEpoch}${p.extension(image.path)}',
      );
      await File(image.path).copy(target);
      setState(() {
        _pathFoto = target;
        _analyzing = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Analisis selesai. Periksa hasilnya sebelum disimpan.',
            ),
          ),
        );
      }
    } on GeminiException catch (error) {
      setState(() => _analyzing = false);
      if (!mounted) return;
      showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Analisis belum berhasil'),
          content: Text(error.message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Isi manual'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                _pickPhoto(source);
              },
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      );
    } catch (_) {
      setState(() => _analyzing = false);
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_pathFoto == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih atau ambil foto pakaian dulu')),
      );
      return;
    }

    setState(() => _analyzing = true);
    final old = widget.item;
    final item = ClothingItem(
      id: old?.id,
      nama: _nama.text.trim(),
      kategori: _kategori,
      jenis: _jenis.text.trim(),
      warnaUtama: _warnaUtama.text.trim(),
      warnaPendukung: _warnaPendukung,
      motif: _motif.text.trim().isEmpty ? 'lainnya' : _motif.text.trim(),
      bahanPerkiraan: _bahan.text.trim(),
      gaya: _gaya,
      formalitas: _formalitas,
      cocokCuaca: _cocokCuaca,
      cocokAcara: _cocokAcara,
      catatan: _catatan.text.trim(),
      pathFoto: _pathFoto!,
      dibuatPada: old?.dibuatPada ?? DateTime.now(),
      terakhirDipakai: old?.terakhirDipakai,
    );

    if (old == null) {
      await ref.read(clothingProvider.notifier).addClothing(item);
    } else {
      await ref.read(clothingProvider.notifier).updateClothing(item);
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.item == null ? 'Tambah Baju' : 'Detail Baju'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: _pathFoto == null
                    ? Container(
                        color: Theme.of(
                          context,
                        ).colorScheme.surfaceContainerHighest,
                        child: const Icon(Icons.checkroom_outlined, size: 72),
                      )
                    : Image.file(File(_pathFoto!), fit: BoxFit.cover),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickPhoto(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt),
                    label: const Text('Kamera'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickPhoto(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library),
                    label: const Text('Galeri'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nama,
              decoration: const InputDecoration(labelText: 'Nama baju'),
              validator: (v) => v!.trim().isEmpty ? 'Wajib diisi' : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _kategori,
              decoration: const InputDecoration(labelText: 'Kategori'),
              items: const [
                'atasan',
                'bawahan',
                'outer',
                'dress',
                'sepatu',
                'aksesoris',
              ].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
              onChanged: (v) => setState(() => _kategori = v!),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _jenis,
              decoration: const InputDecoration(labelText: 'Jenis'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _warnaUtama,
              decoration: const InputDecoration(labelText: 'Warna utama'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _motif,
              decoration: const InputDecoration(labelText: 'Motif'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _bahan,
              decoration: const InputDecoration(labelText: 'Bahan perkiraan'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              initialValue: _formalitas,
              decoration: const InputDecoration(labelText: 'Formalitas 1–5'),
              items: List.generate(5, (i) => i + 1)
                  .map((e) => DropdownMenuItem(value: e, child: Text('$e')))
                  .toList(),
              onChanged: (v) => setState(() => _formalitas = v!),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _catatan,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Catatan'),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _analyzing ? null : _save,
              child: _analyzing
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Simpan Baju'),
            ),
            if (widget.item != null) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _analyzing
                    ? null
                    : () async {
                        final yakin = await showDialog<bool>(
                          context: context,
                          builder: (dialogContext) => AlertDialog(
                            title: const Text('Hapus baju?'),
                            content: const Text(
                              'Baju ini akan dihapus dari lemari.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () =>
                                    Navigator.pop(dialogContext, false),
                                child: const Text('Batal'),
                              ),
                              FilledButton(
                                onPressed: () =>
                                    Navigator.pop(dialogContext, true),
                                child: const Text('Hapus'),
                              ),
                            ],
                          ),
                        );
                        if (yakin == true && widget.item?.id != null) {
                          await ref
                              .read(clothingProvider.notifier)
                              .deleteClothing(widget.item!.id!);
                          if (!mounted) return;
                          Navigator.of(context).pop();
                        }
                      },
                icon: const Icon(Icons.delete_outline),
                label: const Text('Hapus Baju'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
