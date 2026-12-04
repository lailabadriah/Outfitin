import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/clothing_item.dart';
import '../models/outfit_recommendation.dart';
import '../providers/clothing_provider.dart';

class OutfitResultScreen extends ConsumerWidget {
  final List<dynamic> rawOutfits;
  final String shoppingSuggestion;

  const OutfitResultScreen({
    super.key,
    required this.rawOutfits,
    required this.shoppingSuggestion,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clothingState = ref.watch(clothingProvider);
    final List<ClothingItem> clothing = switch (clothingState) {
      AsyncData(:final value) => value,
      _ => const <ClothingItem>[],
    };

    final recommendations = rawOutfits
        .whereType<Map>()
        .map(
          (raw) => OutfitRecommendation.fromMap(Map<String, dynamic>.from(raw)),
        )
        .map((recommendation) {
          final validItems = recommendation.resolveItems(clothing);
          final validIds = validItems
              .map((item) => item.id)
              .whereType<int>()
              .toList();
          return OutfitRecommendation(
            judul: recommendation.judul,
            itemIds: validIds,
            alasan: recommendation.alasan,
            tips: recommendation.tips,
          );
        })
        .where((recommendation) => recommendation.itemIds.isNotEmpty)
        .take(3)
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Pilihan Outfit')),
      body: recommendations.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.sentiment_satisfied_alt_outlined,
                      size: 64,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Belum ada pilihan yang cocok dengan baju di lemari.',
                      textAlign: TextAlign.center,
                    ),
                    if (shoppingSuggestion.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        'Saran: $shoppingSuggestion',
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ],
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              itemCount:
                  recommendations.length + (shoppingSuggestion.isEmpty ? 0 : 1),
              itemBuilder: (context, index) {
                if (index == recommendations.length) {
                  return Card(
                    child: ListTile(
                      leading: const Icon(Icons.shopping_bag_outlined),
                      title: const Text('Saran belanja'),
                      subtitle: Text(shoppingSuggestion),
                    ),
                  );
                }

                final recommendation = recommendations[index];
                final items = recommendation.resolveItems(clothing);

                return Card(
                  margin: const EdgeInsets.only(bottom: 16),
                  clipBehavior: Clip.antiAlias,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(child: Text('${index + 1}')),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                recommendation.judul,
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 180,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: items.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 10),
                            itemBuilder: (context, itemIndex) {
                              final item = items[itemIndex];
                              return SizedBox(
                                width: 135,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Expanded(
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(12),
                                        child: File(item.pathFoto).existsSync()
                                            ? Image.file(
                                                File(item.pathFoto),
                                                fit: BoxFit.cover,
                                              )
                                            : const ColoredBox(
                                                color: Colors.grey,
                                                child: Icon(Icons.broken_image),
                                              ),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      item.nama,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodyMedium,
                                    ),
                                    Text(
                                      item.kategori,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(recommendation.alasan),
                        if (recommendation.tips.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Tips: ${recommendation.tips}',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
