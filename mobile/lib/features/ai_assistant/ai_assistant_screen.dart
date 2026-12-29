import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lifeos/core/theme/lifeos_icons.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/lifeos_theme.dart';
import '../../core/widgets/premium_widgets.dart';
import '../dashboard/dashboard_screen.dart';
import '../life_events/life_events_screen.dart';
import '../reminders/reminders_screen.dart';

class AiAssistantScreen extends ConsumerStatefulWidget {
  final String? initialPrompt;
  const AiAssistantScreen({super.key, this.initialPrompt});

  @override
  ConsumerState<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends ConsumerState<AiAssistantScreen> {
  final _msgCtrl = TextEditingController();
  final List<Map<String, dynamic>> _messages = [];
  bool _sending = false;

  final _quickPrompts = const [
    'Joining a new company checklist',
    'Plan an international trip',
    'Renewing health & car insurance',
    'Remind me every Monday to review budget',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialPrompt != null && widget.initialPrompt!.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _send(widget.initialPrompt!));
    }
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    super.dispose();
  }

  Future<void> _send(String text) async {
    final msg = text.trim();
    if (msg.isEmpty || _sending) return;
    _msgCtrl.clear();
    HapticFeedback.lightImpact();

    setState(() {
      _sending = true;
      _messages.add({'role': 'user', 'text': msg});
    });

    try {
      final res = await ref.read(dioProvider).post('/ai/chat', data: {'message': msg});
      setState(() {
        _messages.add({'role': 'assistant', 'proposal': Map<String, dynamic>.from(res.data)});
      });
    } catch (e) {
      setState(() {
        _messages.add({'role': 'error', 'text': 'Could not reach AI assistant: $e'});
      });
    } finally {
      setState(() => _sending = false);
    }
  }

  Future<void> _confirmProposal(int index, String id, bool accept) async {
    HapticFeedback.mediumImpact();
    final endpoint = accept ? '/ai/proposals/$id/confirm' : '/ai/proposals/$id/reject';
    final res = await ref.read(dioProvider).post(endpoint);
    setState(() {
      _messages[index]['proposal'] = Map<String, dynamic>.from(res.data);
    });
    if (accept) {
      ref.invalidate(dashboardProvider);
      ref.invalidate(lifeEventsProvider(null));
      ref.invalidate(remindersProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 44,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            scrollDirection: Axis.horizontal,
            itemCount: _quickPrompts.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, i) => ActionChip(
              avatar: const Icon(LucideIcons.sparkles, size: 14, color: LifeOsColors.cyan),
              label: Text(_quickPrompts[i], style: const TextStyle(fontSize: 12)),
              onPressed: () => _send(_quickPrompts[i]),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: _messages.isEmpty
              ? ListView(
                  padding: const EdgeInsets.all(20),
                  children: const [
                    EmptyStateCard(
                      icon: LucideIcons.bot,
                      title: 'LifeOS AI Assistant',
                      subtitle:
                          'Ask me to generate checklists, schedule recurring reminders, or plan a life event. Every action asks for your confirmation first.',
                    ),
                  ],
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
                  itemCount: _messages.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, i) {
                    final item = _messages[i];
                    if (item['role'] == 'user') {
                      return Align(
                        alignment: Alignment.centerRight,
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 300),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(
                            color: LifeOsColors.primary,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Text(item['text'] ?? '', style: const TextStyle(color: Colors.white)),
                        ),
                      );
                    }
                    if (item['role'] == 'error') {
                      return GlassCard(
                        child: Text(item['text'] ?? '', style: const TextStyle(color: LifeOsColors.coral)),
                      );
                    }
                    final prop = Map<String, dynamic>.from(item['proposal']);
                    final payload = Map<String, dynamic>.from(prop['payload'] ?? {});
                    final tasks = List<Map<String, dynamic>>.from(
                      (payload['tasks'] as List? ?? []).map((e) => Map<String, dynamic>.from(e)),
                    );
                    final pending = prop['status'] == 'PENDING';
                    final executed = prop['status'] == 'EXECUTED';

                    return GlassCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(LucideIcons.sparkles, size: 16, color: LifeOsColors.cyan),
                              const SizedBox(width: 8),
                              const Text('LifeOS AI', style: TextStyle(fontWeight: FontWeight.w700)),
                              const Spacer(),
                              if (executed && prop['actionType'] != 'SUGGESTION_ONLY')
                                const Chip(
                                  label: Text('Applied', style: TextStyle(fontSize: 11)),
                                  backgroundColor: Color(0x2210B981),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(prop['assistantMessage'] ?? ''),
                          if (payload['eventTitle'] != null) ...[
                            const SizedBox(height: 10),
                            Text('Plan: ${payload['eventTitle']}',
                                style: const TextStyle(fontWeight: FontWeight.w700)),
                          ],
                          if (tasks.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            ...tasks.map((t) => Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 3),
                                  child: Row(
                                    children: [
                                      const Icon(LucideIcons.checkCircle, size: 14, color: LifeOsColors.primary),
                                      const SizedBox(width: 8),
                                      Expanded(child: Text(t['title'] ?? '', style: const TextStyle(fontSize: 13))),
                                    ],
                                  ),
                                )),
                          ],
                          if (payload['reminderTitle'] != null) ...[
                            const SizedBox(height: 8),
                            Text('Reminder: ${payload['reminderTitle']} (${payload['recurrence'] ?? 'NONE'})',
                                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                          ],
                          if (pending) ...[
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                Expanded(
                                  child: FilledButton.icon(
                                    onPressed: () => _confirmProposal(i, prop['id'].toString(), true),
                                    icon: const Icon(LucideIcons.check, size: 16),
                                    label: const Text('Confirm & Apply'),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                OutlinedButton(
                                  onPressed: () => _confirmProposal(i, prop['id'].toString(), false),
                                  child: const Text('Discard'),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _msgCtrl,
                  onSubmitted: _send,
                  decoration: const InputDecoration(
                    hintText: 'Ask LifeOS AI to plan, remind, or organize...',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              IconButton.filled(
                onPressed: _sending ? null : () => _send(_msgCtrl.text),
                icon: _sending
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(LucideIcons.send),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
