import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos/core/theme/lifeos_icons.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/lifeos_theme.dart';
import '../../core/widgets/premium_widgets.dart';
import '../dashboard/dashboard_screen.dart';

final vaultDocumentsProvider = FutureProvider.family<List<Map<String, dynamic>>, String?>((ref, category) async {
  final res = await ref.read(dioProvider).get(
        '/documents',
        queryParameters: category == null ? null : {'category': category},
      );
  return List<Map<String, dynamic>>.from(
    (res.data as List).map((e) => Map<String, dynamic>.from(e)),
  );
});

class VaultScreen extends ConsumerStatefulWidget {
  const VaultScreen({super.key});

  @override
  ConsumerState<VaultScreen> createState() => _VaultScreenState();
}

class _VaultScreenState extends ConsumerState<VaultScreen> {
  String? _selectedCategory;
  final _categories = const ['ALL', 'IDENTITY', 'INSURANCE', 'FINANCE', 'VEHICLE', 'HOME', 'TRAVEL', 'MEDICAL'];

  Future<void> _uploadDocument() async {
    final result = await FilePicker.platform.pickFiles(withData: kIsWeb);
    if (result == null || result.files.isEmpty) return;
    final picked = result.files.single;

    if (!mounted) return;
    final titleCtrl = TextEditingController(text: picked.name);
    final expiryCtrl = TextEditingController();
    String category = 'IDENTITY';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Save to Secure Vault',
                  style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Document Title')),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: category,
                items: _categories
                    .where((c) => c != 'ALL')
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) => setModalState(() => category = v ?? 'IDENTITY'),
                decoration: const InputDecoration(labelText: 'Category'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: expiryCtrl,
                decoration: const InputDecoration(
                  labelText: 'Expiry Date (optional, YYYY-MM-DD)',
                  hintText: '2027-12-31',
                ),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: () async {
                  final MultipartFile mf;
                  if (picked.bytes != null) {
                    mf = MultipartFile.fromBytes(picked.bytes!, filename: picked.name);
                  } else if (picked.path != null) {
                    mf = await MultipartFile.fromFile(picked.path!, filename: picked.name);
                  } else {
                    return;
                  }
                  final form = FormData.fromMap({
                    'file': mf,
                    'title': titleCtrl.text.trim(),
                    'category': category,
                    if (expiryCtrl.text.trim().isNotEmpty) 'expiryDate': expiryCtrl.text.trim(),
                  });
                  await ref.read(dioProvider).post('/documents/upload', data: form);
                  ref.invalidate(vaultDocumentsProvider(_selectedCategory));
                  ref.invalidate(dashboardProvider);
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                icon: const Icon(LucideIcons.uploadCloud),
                label: const Text('Upload & Encrypt'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _summarize(String docId) async {
    HapticFeedback.lightImpact();
    await ref.read(dioProvider).post('/documents/$docId/summarize');
    ref.invalidate(vaultDocumentsProvider(_selectedCategory));
  }

  @override
  Widget build(BuildContext context) {
    final asyncDocs = ref.watch(vaultDocumentsProvider(_selectedCategory));

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _uploadDocument,
        icon: const Icon(LucideIcons.upload),
        label: const Text('Upload'),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 46,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              scrollDirection: Axis.horizontal,
              itemCount: _categories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final cat = _categories[i];
                final active = (cat == 'ALL' && _selectedCategory == null) || cat == _selectedCategory;
                return ChoiceChip(
                  label: Text(cat),
                  selected: active,
                  onSelected: (_) => setState(() => _selectedCategory = cat == 'ALL' ? null : cat),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: asyncDocs.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (docs) {
                if (docs.isEmpty) {
                  return ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      EmptyStateCard(
                        icon: LucideIcons.folderLock,
                        title: 'Your Document Vault is empty',
                        subtitle: 'Store passports, insurance policies, vehicle papers & get AI summaries + expiry alerts.',
                        actionLabel: 'Upload Document',
                        onAction: _uploadDocument,
                      ),
                    ],
                  );
                }
                return RefreshIndicator(
                  onRefresh: () => ref.refresh(vaultDocumentsProvider(_selectedCategory).future),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(18, 6, 18, 96),
                    itemCount: docs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, i) {
                      final d = docs[i];
                      final sizeKb = (((d['fileSize'] ?? 0) as num) / 1024).toStringAsFixed(1);
                      return GlassCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                CategoryBadge(category: d['category'] ?? 'OTHER'),
                                if (d['expiryDate'] != null)
                                  Text(
                                    'Exp ${d['expiryDate']}',
                                    style: const TextStyle(
                                      color: LifeOsColors.amber,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(d['title'] ?? '',
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                            const SizedBox(height: 4),
                            Text('${d['fileName']} · $sizeKb KB',
                                style: const TextStyle(fontSize: 12, color: Colors.grey)),
                            if (d['aiSummary'] != null) ...[
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: LifeOsColors.cyan.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(d['aiSummary'], style: const TextStyle(fontSize: 12, height: 1.4)),
                              ),
                            ],
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton.icon(
                                  onPressed: () => _summarize(d['id'].toString()),
                                  icon: const Icon(LucideIcons.sparkles, size: 15),
                                  label: Text(d['aiSummary'] == null ? 'AI Summarize' : 'Refresh Summary'),
                                ),
                                IconButton(
                                  tooltip: 'Delete',
                                  onPressed: () async {
                                    await ref.read(dioProvider).delete('/documents/${d['id']}');
                                    ref.invalidate(vaultDocumentsProvider(_selectedCategory));
                                    ref.invalidate(dashboardProvider);
                                  },
                                  icon: const Icon(LucideIcons.trash2, size: 18, color: LifeOsColors.coral),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
