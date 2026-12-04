import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/clothing_item.dart';
import '../services/database_service.dart';

final clothingProvider =
    NotifierProvider<ClothingNotifier, AsyncValue<List<ClothingItem>>>(
      ClothingNotifier.new,
    );

class ClothingNotifier extends Notifier<AsyncValue<List<ClothingItem>>> {
  @override
  AsyncValue<List<ClothingItem>> build() {
    loadClothing();
    return const AsyncValue.loading();
  }

  Future<void> loadClothing() async {
    state = const AsyncValue.loading();
    try {
      final items = await DatabaseService.instance.getAllClothing();
      state = AsyncValue.data(items);
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
    }
  }

  Future<void> addClothing(ClothingItem item) async {
    await DatabaseService.instance.insertClothing(item);
    await loadClothing();
  }

  Future<void> updateClothing(ClothingItem item) async {
    await DatabaseService.instance.updateClothing(item);
    await loadClothing();
  }

  Future<void> deleteClothing(int id) async {
    await DatabaseService.instance.deleteClothing(id);
    await loadClothing();
  }
}
