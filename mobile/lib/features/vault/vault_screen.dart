import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/data/lifeos_store.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/lifeos_icons.dart';
import '../../core/theme/lifeos_theme.dart';
import '../../core/widgets/premium_widgets.dart';

class VaultScreen extends ConsumerStatefulWidget {
  const VaultScreen({super.key});

  @override
  ConsumerState<VaultScreen> createState() => _VaultScreenState();
}

class _VaultScreenState extends ConsumerState<VaultScreen> {
  String? _selectedCategory;
  String _search = '';
  final _categories = const ['ALL', 'IDENTITY', 'INSURANCE', 'FINANCE', 'VEHICLE', 'HOME', 'TRAVEL', 'MEDICAL'];

  Future<void> _uploadDocument() async {
    final isDemo = ref.read(isDemoModeProvider);
    PlatformFile? picked;
    if (!isDemo) {
      final files = await FilePicker.pickFiles();
      if (files.isEmpty) return;
      picked = files.first;
    }

    if (!mounted) return;
    final titleCtrl = TextEditingController(text: picked?.name ?? 'Policy Document.pdf');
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
                  final file = picked;
                  if (isDemo || file == null) {
                    await ref.read(lifeOsStoreProvider.notifier).addDemoDocument(
                          titleCtrl.text.trim(),
                          category,
                          '${titleCtrl.text.trim().toLowerCase().replaceAll(' ', '_')}.pdf',
                          512000,
                          expiryCtrl.text.trim().isEmpty ? null : expiryCtrl.text.trim(),
                        );
                  } else {
                    final MultipartFile mf;
                    if (kIsWeb) {
                      final bytes = await file.readAsBytes();
                      mf = MultipartFile.fromBytes(bytes, filename: file.name);
                    } else if (file.path != null) {
                      mf = await MultipartFile.fromFile(file.path!, filename: file.name);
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
                    await ref.read(lifeOsStoreProvider.notifier).refresh();
                  }
                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                    LifeOsFeedback.showSuccess(context, 'Document saved to Vault');
                  }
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

  void _previewDocument(Map<String, dynamic> doc) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                CategoryBadge(category: doc['category'] ?? 'OTHER'),
                if (doc['expiryDate'] != null)
                  Text('Expires ${doc['expiryDate']}',
                      style: const TextStyle(color: LifeOsColors.amber, fontWeight: FontWeight.w700)),
              ],
            ),
            const SizedBox(height: 12),
            Text(doc['title'] ?? '', style: Theme.of(ctx).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text('File: ${doc['fileName']}', style: const TextStyle(color: Colors.grey, fontSize: 13)),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: LifeOsColors.cyan.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                doc['aiSummary'] ?? 'Tap "AI Summarize" to generate an intelligent summary of this document.',
                style: const TextStyle(fontSize: 13, height: 1.45),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () async {
                  Navigator.pop(ctx);
                  final ok = await _confirmAiConsent(doc['title']?.toString() ?? 'this document');
                  if (!ok) return;
                  await ref.read(lifeOsStoreProvider.notifier).summarizeDocument(doc['id'].toString(), consentGranted: true);
                  if (mounted) LifeOsFeedback.showSuccess(context, 'AI summary updated');
                },
                icon: const Icon(LucideIcons.sparkles),
                label: const Text('AI Summarize'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<bool> _confirmAiConsent(String docTitle) async {
    final res = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('AI Document Analysis Consent'),
        content: Text(
          'Allow LifeOS AI to analyze "$docTitle" to generate a summary, detect expiry dates, and suggest reminders?',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Allow & Summarize')),
        ],
      ),
    );
    return res == true;
  }

  @override
  Widget build(BuildContext context) {
    final asyncData = ref.watch(lifeOsStoreProvider);

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _uploadDocument,
        icon: const Icon(LucideIcons.upload),
        label: const Text('Upload'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: TextField(
              onChanged: (v) => setState(() => _search = v),
              decoration: const InputDecoration(
                hintText: 'Search documents...',
                prefixIcon: Icon(LucideIcons.search, size: 18),
              ),
            ),
          ),
          const SizedBox(height: 10),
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
            child: asyncData.when(
              loading: () => const LoadingSkeletonList(),
              error: (e, _) => Padding(
                padding: const EdgeInsets.all(20),
                child: ErrorStateCard(message: e.toString(), onRetry: () => ref.read(lifeOsStoreProvider.notifier).refresh()),
              ),
              data: (data) {
                final docs = data.documents.where((d) {
                  final matchCat = _selectedCategory == null ||
                      (d['category'] ?? '').toString().toUpperCase() == _selectedCategory;
                  final matchSearch = _search.isEmpty ||
                      (d['title'] ?? '').toString().toLowerCase().contains(_search.toLowerCase());
                  return matchCat && matchSearch;
                }).toList();

                if (docs.isEmpty) {
                  return ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      EmptyStateCard(
                        icon: LucideIcons.folderLock,
                        title: 'No documents found',
                        subtitle: 'Store passports, insurance policies, vehicle papers & get AI summaries + expiry alerts.',
                        actionLabel: 'Upload Document',
                        onAction: _uploadDocument,
                      ),
                    ],
                  );
                }
                return RefreshIndicator(
                  onRefresh: () => ref.read(lifeOsStoreProvider.notifier).refresh(),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(18, 6, 18, 96),
                    itemCount: docs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, i) {
                      final d = docs[i];
                      final sizeKb = (((d['fileSize'] ?? 0) as num) / 1024).toStringAsFixed(1);
                      return GlassCard(
                        onTap: () => _previewDocument(d),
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
                                  onPressed: () async {
                                    HapticFeedback.lightImpact();
                                    final ok = await _confirmAiConsent(d['title']?.toString() ?? 'this document');
                                    if (!ok) return;
                                    await ref
                                        .read(lifeOsStoreProvider.notifier)
                                        .summarizeDocument(d['id'].toString(), consentGranted: true);
                                  },
                                  icon: const Icon(LucideIcons.sparkles, size: 15),
                                  label: Text(d['aiSummary'] == null ? 'AI Summarize' : 'Refresh Summary'),
                                ),
                                IconButton(
                                  tooltip: 'Delete',
                                  onPressed: () => ref.read(lifeOsStoreProvider.notifier).deleteDocument(d['id'].toString()),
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
