import '../models/clothing_item.dart';

class OutfitRecommendation {
  final String judul;
  final List<int> itemIds;
  final String alasan;
  final String tips;

  const OutfitRecommendation({
    required this.judul,
    required this.itemIds,
    required this.alasan,
    required this.tips,
  });

  factory OutfitRecommendation.fromMap(Map<String, dynamic> map) {
    final rawIds = map['item_ids'] is List ? map['item_ids'] as List : const [];
    final ids = rawIds
        .map((value) => int.tryParse(value.toString()))
        .whereType<int>()
        .toList();

    return OutfitRecommendation(
      judul: map['judul']?.toString() ?? 'Pilihan outfit',
      itemIds: ids,
      alasan: map['alasan']?.toString() ?? '',
      tips: map['tips']?.toString() ?? '',
    );
  }

  List<ClothingItem> resolveItems(List<ClothingItem> clothing) {
    final byId = {for (final item in clothing) item.id: item};
    return itemIds
        .map((id) => byId[id])
        .whereType<ClothingItem>()
        .toSet()
        .toList();
  }
}
