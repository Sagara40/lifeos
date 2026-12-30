import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../network/api_client.dart';

class LifeOsData {
  final Map<String, dynamic> profile;
  final Map<String, dynamic> preferences;
  final List<Map<String, dynamic>> lifeEvents;
  final List<Map<String, dynamic>> tasks;
  final List<Map<String, dynamic>> goals;
  final List<Map<String, dynamic>> documents;
  final List<Map<String, dynamic>> reminders;
  final List<Map<String, dynamic>> familyGroups;
  final List<Map<String, dynamic>> pendingInvites;
  final List<Map<String, dynamic>> achievements;

  const LifeOsData({
    required this.profile,
    required this.preferences,
    required this.lifeEvents,
    required this.tasks,
    required this.goals,
    required this.documents,
    required this.reminders,
    required this.familyGroups,
    required this.pendingInvites,
    required this.achievements,
  });

  LifeOsData copyWith({
    Map<String, dynamic>? profile,
    Map<String, dynamic>? preferences,
    List<Map<String, dynamic>>? lifeEvents,
    List<Map<String, dynamic>>? tasks,
    List<Map<String, dynamic>>? goals,
    List<Map<String, dynamic>>? documents,
    List<Map<String, dynamic>>? reminders,
    List<Map<String, dynamic>>? familyGroups,
    List<Map<String, dynamic>>? pendingInvites,
    List<Map<String, dynamic>>? achievements,
  }) {
    return LifeOsData(
      profile: profile ?? this.profile,
      preferences: preferences ?? this.preferences,
      lifeEvents: lifeEvents ?? this.lifeEvents,
      tasks: tasks ?? this.tasks,
      goals: goals ?? this.goals,
      documents: documents ?? this.documents,
      reminders: reminders ?? this.reminders,
      familyGroups: familyGroups ?? this.familyGroups,
      pendingInvites: pendingInvites ?? this.pendingInvites,
      achievements: achievements ?? this.achievements,
    );
  }

  Map<String, int> get categoryProgress {
    const categories = ['CAREER', 'FINANCE', 'TRAVEL', 'VEHICLE', 'HOME', 'EDUCATION', 'HEALTH', 'PERSONAL'];
    final Map<String, int> out = {};
    for (final cat in categories) {
      final matching = lifeEvents.where((e) => (e['category'] ?? '').toString().toUpperCase() == cat).toList();
      if (matching.isNotEmpty) {
        final avg = matching.map((e) => (e['progressPercent'] ?? 0) as int).reduce((a, b) => a + b) / matching.length;
        out[cat] = avg.round();
      }
    }
    return out;
  }

  Map<String, dynamic> get stats {
    final totalTasks = tasks.length;
    final completedTasks = tasks.where((t) => t['status'] == 'DONE').length;
    final rate = totalTasks == 0 ? 0 : ((completedTasks * 100) / totalTasks).round();
    final activeEvents = lifeEvents.where((e) => e['status'] != 'COMPLETED').length;
    final activeReminders = reminders.where((r) => r['status'] == 'ACTIVE').length;
    final expiring = documents.where((d) => d['expiryDate'] != null).length;
    return {
      'totalTasks': totalTasks,
      'completedTasks': completedTasks,
      'completionRatePercent': rate,
      'activeLifeEvents': activeEvents,
      'totalDocuments': documents.length,
      'expiringSoonDocuments': expiring,
      'activeReminders': activeReminders,
    };
  }

  static LifeOsData sample() {
    final now = DateTime.now();
    return LifeOsData(
      profile: {
        'id': 'demo-user-01',
        'email': 'aarav.mehta@lifeos.app',
        'fullName': 'Aarav Mehta',
        'oauthProvider': 'GOOGLE',
        'dailyStreak': 12,
        'longestStreak': 19,
        'xpPoints': 1420,
      },
      preferences: {
        'theme': 'DARK',
        'pushNotifications': true,
        'expiryAlerts': true,
        'expiryLeadDays': 14,
        'locale': 'en-IN',
      },
      lifeEvents: [
        {
          'id': 'ev-1',
          'title': 'Senior Engineer Onboarding at NovaTech',
          'description': 'Complete paperwork, tax setup, health benefits & 90-day ramp plan.',
          'category': 'CAREER',
          'status': 'IN_PROGRESS',
          'targetDate': now.add(const Duration(days: 14)).toIso8601String(),
          'progressPercent': 60,
        },
        {
          'id': 'ev-2',
          'title': 'Tokyo & Kyoto Autumn Trip',
          'description': 'Flights, JR Pass, hotel bookings & travel insurance.',
          'category': 'TRAVEL',
          'status': 'IN_PROGRESS',
          'targetDate': now.add(const Duration(days: 38)).toIso8601String(),
          'progressPercent': 50,
        },
        {
          'id': 'ev-3',
          'title': 'Annual Insurance & Tax Audit',
          'description': 'Renew family health policy, term life & file quarterly advance tax.',
          'category': 'FINANCE',
          'status': 'IN_PROGRESS',
          'targetDate': now.add(const Duration(days: 20)).toIso8601String(),
          'progressPercent': 33,
        },
        {
          'id': 'ev-4',
          'title': 'Honda Civic Annual Service & PUC',
          'description': '40,000 km service, tire rotation & insurance renewal.',
          'category': 'VEHICLE',
          'status': 'PLANNED',
          'targetDate': now.add(const Duration(days: 10)).toIso8601String(),
          'progressPercent': 0,
        },
        {
          'id': 'ev-5',
          'title': 'Smart Home Solar & Maintenance',
          'description': 'Roof inspection, filter replacement & smart thermostat calibration.',
          'category': 'HOME',
          'status': 'COMPLETED',
          'targetDate': now.subtract(const Duration(days: 2)).toIso8601String(),
          'progressPercent': 100,
        },
      ],
      tasks: [
        {'id': 't-1', 'lifeEventId': 'ev-1', 'title': 'Upload signed offer letter to Vault', 'priority': 'URGENT', 'status': 'DONE', 'aiGenerated': true, 'dueAt': now.toIso8601String()},
        {'id': 't-2', 'lifeEventId': 'ev-1', 'title': 'Complete background verification & PAN/tax KYC', 'priority': 'HIGH', 'status': 'DONE', 'aiGenerated': true, 'dueAt': now.toIso8601String()},
        {'id': 't-3', 'lifeEventId': 'ev-1', 'title': 'Enroll in corporate health insurance', 'priority': 'HIGH', 'status': 'DONE', 'aiGenerated': true, 'dueAt': now.toIso8601String()},
        {'id': 't-4', 'lifeEventId': 'ev-1', 'title': 'Configure MacBook & security keys', 'priority': 'MEDIUM', 'status': 'TODO', 'aiGenerated': true, 'dueAt': now.add(const Duration(days: 1)).toIso8601String()},
        {'id': 't-5', 'lifeEventId': 'ev-1', 'title': 'Schedule 1:1 coffee chats with team', 'priority': 'LOW', 'status': 'TODO', 'aiGenerated': true, 'dueAt': now.add(const Duration(days: 3)).toIso8601String()},
        {'id': 't-6', 'lifeEventId': 'ev-2', 'title': 'Verify passport validity (6+ months)', 'priority': 'URGENT', 'status': 'DONE', 'aiGenerated': true, 'dueAt': now.toIso8601String()},
        {'id': 't-7', 'lifeEventId': 'ev-2', 'title': 'Book Shinkansen & Kyoto ryokan', 'priority': 'HIGH', 'status': 'TODO', 'aiGenerated': false, 'dueAt': now.add(const Duration(days: 2)).toIso8601String()},
        {'id': 't-8', 'lifeEventId': 'ev-3', 'title': 'Compare family floater insurance quotes', 'priority': 'HIGH', 'status': 'DONE', 'aiGenerated': false, 'dueAt': now.toIso8601String()},
        {'id': 't-9', 'lifeEventId': 'ev-3', 'title': 'Download Form 26AS & AIS statement', 'priority': 'MEDIUM', 'status': 'TODO', 'aiGenerated': false, 'dueAt': now.add(const Duration(days: 4)).toIso8601String()},
        {'id': 't-10', 'lifeEventId': 'ev-3', 'title': 'Pay quarterly advance tax installment', 'priority': 'URGENT', 'status': 'TODO', 'aiGenerated': false, 'dueAt': now.add(const Duration(days: 5)).toIso8601String()},
        {'id': 't-11', 'lifeEventId': 'ev-4', 'title': 'Book Honda service slot for Saturday 10 AM', 'priority': 'HIGH', 'status': 'TODO', 'aiGenerated': false, 'dueAt': now.add(const Duration(days: 2)).toIso8601String()},
        {'id': 't-12', 'lifeEventId': 'ev-5', 'title': 'Replace RO & HVAC air filters', 'priority': 'LOW', 'status': 'DONE', 'aiGenerated': false, 'dueAt': now.subtract(const Duration(days: 1)).toIso8601String()},
      ],
      goals: [
        {'id': 'g-1', 'title': 'Emergency Fund Reserve', 'category': 'FINANCE', 'targetValue': 100.0, 'currentValue': 65.0, 'progressPercent': 65, 'unit': '%', 'status': 'ACTIVE'},
        {'id': 'g-2', 'title': '10K Morning Run Training', 'category': 'HEALTH', 'targetValue': 100.0, 'currentValue': 40.0, 'progressPercent': 40, 'unit': 'km', 'status': 'ACTIVE'},
      ],
      documents: [
        {
          'id': 'doc-1',
          'title': 'Indian Passport (Aarav)',
          'category': 'IDENTITY',
          'fileName': 'passport_aarav_2031.pdf',
          'fileSize': 1482000,
          'expiryDate': '2031-08-19',
          'aiSummary': 'Valid international passport issued in Mumbai. 6+ months validity confirmed for Japan travel.',
        },
        {
          'id': 'doc-2',
          'title': 'Comprehensive Car Insurance',
          'category': 'VEHICLE',
          'fileName': 'honda_civic_policy_2027.pdf',
          'fileSize': 924000,
          'expiryDate': '2027-01-18',
          'aiSummary': 'Zero-depreciation motor policy #MH-02-9941. Renewal due in 19 days; IDV ₹9.4L with roadside assistance.',
        },
        {
          'id': 'doc-3',
          'title': 'Family Health Insurance Policy',
          'category': 'INSURANCE',
          'fileName': 'family_health_shield.pdf',
          'fileSize': 2150000,
          'expiryDate': '2027-02-10',
          'aiSummary': '₹15L family floater covering 3 members with cashless hospitalization & annual health checkup.',
        },
        {
          'id': 'doc-4',
          'title': 'NovaTech Signed Offer Letter',
          'category': 'FINANCE',
          'fileName': 'novatech_offer_signed.pdf',
          'fileSize': 640000,
          'expiryDate': null,
          'aiSummary': 'Senior Software Engineer offer with joining date, compensation breakdown, and RSU vesting schedule.',
        },
      ],
      reminders: [
        {'id': 'rem-1', 'title': 'Renew Car Insurance (#MH-02-9941)', 'notes': 'Zero-dep policy expires Jan 18', 'remindAt': now.add(const Duration(hours: 18)).toIso8601String(), 'recurrence': 'YEARLY', 'status': 'ACTIVE'},
        {'id': 'rem-2', 'title': 'Weekly Money & Budget Review', 'notes': 'Check expenses, SIPs & credit card bills', 'remindAt': now.add(const Duration(days: 2)).toIso8601String(), 'recurrence': 'WEEKLY', 'status': 'ACTIVE'},
        {'id': 'rem-3', 'title': 'Pay Fiber & Electricity Bills', 'notes': 'Auto-pay verification', 'remindAt': now.add(const Duration(days: 5)).toIso8601String(), 'recurrence': 'MONTHLY', 'status': 'ACTIVE'},
        {'id': 'rem-4', 'title': 'Evening Walk & Hydration Check', 'notes': '30 min walk + 2.5L water', 'remindAt': now.add(const Duration(hours: 4)).toIso8601String(), 'recurrence': 'DAILY', 'status': 'ACTIVE'},
      ],
      familyGroups: [
        {
          'id': 'fam-1',
          'name': 'Mehta Household',
          'ownerId': 'demo-user-01',
          'members': [
            {'id': 'm-1', 'invitedEmail': 'aarav.mehta@lifeos.app', 'role': 'OWNER', 'status': 'ACCEPTED', 'canViewDocuments': true, 'canEditTasks': true},
            {'id': 'm-2', 'invitedEmail': 'priya.mehta@lifeos.app', 'role': 'ADMIN', 'status': 'ACCEPTED', 'canViewDocuments': true, 'canEditTasks': true},
            {'id': 'm-3', 'invitedEmail': 'rohan.mehta@lifeos.app', 'role': 'VIEWER', 'status': 'ACCEPTED', 'canViewDocuments': false, 'canEditTasks': false},
          ],
        }
      ],
      pendingInvites: [
        {'id': 'inv-1', 'role': 'EDITOR', 'inviteToken': 'demo-token-1', 'groupName': 'Parents Medical & Home'},
      ],
      achievements: [
        {'code': 'STREAK_7', 'title': 'Week Warrior', 'description': 'Maintained a 7-day LifeOS streak'},
        {'code': 'XP_1000', 'title': 'Life Architect', 'description': 'Earned 1,000+ XP managing your life'},
        {'code': 'VAULT_PRO', 'title': 'Vault Guardian', 'description': 'Secured 4+ essential documents'},
      ],
    );
  }
}

final isDemoModeProvider = StateProvider<bool>((ref) => false);

final lifeOsStoreProvider = StateNotifierProvider<LifeOsStore, AsyncValue<LifeOsData>>((ref) {
  return LifeOsStore(ref);
});

class LifeOsStore extends StateNotifier<AsyncValue<LifeOsData>> {
  final Ref ref;
  LifeOsStore(this.ref) : super(AsyncValue.data(LifeOsData.sample()));

  bool get _demo => ref.read(isDemoModeProvider);
  Dio get _dio => ref.read(dioProvider);

  Future<void> refresh() async {
    if (_demo) {
      if (!state.hasValue) state = AsyncValue.data(LifeOsData.sample());
      return;
    }
    state = const AsyncValue.loading();
    try {
      final dash = await _dio.get('/dashboard');
      final eventsRes = await _dio.get('/life-events');
      final tasksRes = await _dio.get('/tasks');
      final goalsRes = await _dio.get('/goals');
      final docsRes = await _dio.get('/documents');
      final remRes = await _dio.get('/reminders');
      final famRes = await _dio.get('/family/groups');
      final invRes = await _dio.get('/family/invitations/pending');
      final prefRes = await _dio.get('/preferences');

      final d = Map<String, dynamic>.from(dash.data);
      final goalsData = goalsRes.data is Map ? (goalsRes.data['items'] as List? ?? []) : (goalsRes.data as List? ?? []);
      state = AsyncValue.data(LifeOsData(
        profile: Map<String, dynamic>.from(d['profile'] ?? {}),
        preferences: Map<String, dynamic>.from(prefRes.data ?? {}),
        lifeEvents: List<Map<String, dynamic>>.from((eventsRes.data as List).map((e) => Map<String, dynamic>.from(e))),
        tasks: List<Map<String, dynamic>>.from((tasksRes.data as List).map((e) => Map<String, dynamic>.from(e))),
        goals: List<Map<String, dynamic>>.from(goalsData.map((e) => Map<String, dynamic>.from(e))),
        documents: List<Map<String, dynamic>>.from((docsRes.data as List).map((e) => Map<String, dynamic>.from(e))),
        reminders: List<Map<String, dynamic>>.from((remRes.data as List).map((e) => Map<String, dynamic>.from(e))),
        familyGroups: List<Map<String, dynamic>>.from((famRes.data as List).map((e) => Map<String, dynamic>.from(e))),
        pendingInvites: List<Map<String, dynamic>>.from((invRes.data as List).map((e) => Map<String, dynamic>.from(e))),
        achievements: List<Map<String, dynamic>>.from((d['achievements'] as List? ?? []).map((e) => Map<String, dynamic>.from(e))),
      ));
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  void loadDemoData() {
    ref.read(isDemoModeProvider.notifier).state = true;
    state = AsyncValue.data(LifeOsData.sample());
  }

  Future<void> toggleTask(String taskId) async {
    final cur = state.valueOrNull;
    if (cur == null) return;

    if (!_demo) {
      await _dio.patch('/tasks/$taskId/toggle');
      await refresh();
      return;
    }

    final updatedTasks = cur.tasks.map((t) {
      if (t['id'] == taskId) {
        final next = t['status'] == 'DONE' ? 'TODO' : 'DONE';
        return {...t, 'status': next};
      }
      return t;
    }).toList();

    final updatedEvents = cur.lifeEvents.map((ev) {
      final evTasks = updatedTasks.where((t) => t['lifeEventId'] == ev['id']).toList();
      if (evTasks.isEmpty) return ev;
      final done = evTasks.where((t) => t['status'] == 'DONE').length;
      final pct = ((done * 100) / evTasks.length).round();
      return {
        ...ev,
        'progressPercent': pct,
        'status': pct == 100 ? 'COMPLETED' : (pct > 0 ? 'IN_PROGRESS' : 'PLANNED'),
      };
    }).toList();

    final xp = (cur.profile['xpPoints'] as int) + 20;
    state = AsyncValue.data(cur.copyWith(
      tasks: updatedTasks,
      lifeEvents: updatedEvents,
      profile: {...cur.profile, 'xpPoints': xp},
    ));
  }

  Future<void> createTask(String title, {String priority = 'MEDIUM', String? lifeEventId, String? dueAt}) async {
    final cur = state.valueOrNull;
    if (cur == null) return;

    if (!_demo) {
      await _dio.post('/tasks', data: {
        'title': title,
        'priority': priority,
        if (lifeEventId != null) 'lifeEventId': lifeEventId,
        if (dueAt != null) 'dueAt': dueAt,
      });
      await refresh();
      return;
    }

    final newTask = {
      'id': 't-${DateTime.now().millisecondsSinceEpoch}',
      'lifeEventId': lifeEventId,
      'title': title,
      'priority': priority,
      'status': 'TODO',
      'aiGenerated': false,
      'dueAt': dueAt ?? DateTime.now().add(const Duration(days: 1)).toIso8601String(),
    };
    state = AsyncValue.data(cur.copyWith(tasks: [newTask, ...cur.tasks]));
  }

  Future<void> deleteTask(String taskId) async {
    final cur = state.valueOrNull;
    if (cur == null) return;
    if (!_demo) {
      await _dio.delete('/tasks/$taskId');
      await refresh();
      return;
    }
    state = AsyncValue.data(cur.copyWith(tasks: cur.tasks.where((t) => t['id'] != taskId).toList()));
  }

  Future<void> createLifeEvent(String title, String description, String category) async {
    final cur = state.valueOrNull;
    if (cur == null) return;
    if (!_demo) {
      await _dio.post('/life-events', data: {
        'title': title,
        'description': description,
        'category': category,
      });
      await refresh();
      return;
    }
    final ev = {
      'id': 'ev-${DateTime.now().millisecondsSinceEpoch}',
      'title': title,
      'description': description,
      'category': category,
      'status': 'PLANNED',
      'targetDate': DateTime.now().add(const Duration(days: 30)).toIso8601String(),
      'progressPercent': 0,
    };
    state = AsyncValue.data(cur.copyWith(lifeEvents: [ev, ...cur.lifeEvents]));
  }

  Future<void> updateLifeEvent(String id, String title, String description, String category) async {
    final cur = state.valueOrNull;
    if (cur == null) return;
    if (!_demo) {
      await _dio.put('/life-events/$id', data: {
        'title': title,
        'description': description,
        'category': category,
      });
      await refresh();
      return;
    }
    final updated = cur.lifeEvents.map((e) {
      if (e['id'] == id) return {...e, 'title': title, 'description': description, 'category': category};
      return e;
    }).toList();
    state = AsyncValue.data(cur.copyWith(lifeEvents: updated));
  }

  Future<void> deleteLifeEvent(String id) async {
    final cur = state.valueOrNull;
    if (cur == null) return;
    if (!_demo) {
      await _dio.delete('/life-events/$id');
      await refresh();
      return;
    }
    state = AsyncValue.data(cur.copyWith(lifeEvents: cur.lifeEvents.where((e) => e['id'] != id).toList()));
  }

  Future<void> createGoal(String title, String category, double targetValue, String unit) async {
    final cur = state.valueOrNull;
    if (cur == null) return;
    if (!_demo) {
      await _dio.post('/goals', data: {
        'title': title,
        'category': category,
        'targetValue': targetValue,
        'currentValue': 0.0,
        'unit': unit,
      });
      await refresh();
      return;
    }
    final g = {
      'id': 'g-${DateTime.now().millisecondsSinceEpoch}',
      'title': title,
      'category': category,
      'targetValue': targetValue,
      'currentValue': 0.0,
      'progressPercent': 0,
      'unit': unit,
      'status': 'ACTIVE',
    };
    state = AsyncValue.data(cur.copyWith(goals: [g, ...cur.goals]));
  }

  Future<void> incrementGoal(String id, double delta) async {
    final cur = state.valueOrNull;
    if (cur == null) return;
    if (!_demo) {
      await _dio.patch('/goals/$id/progress', data: {'delta': delta});
      await refresh();
      return;
    }
    final updated = cur.goals.map((g) {
      if (g['id'] == id) {
        final next = ((g['currentValue'] as num).toDouble()) + delta;
        final target = (g['targetValue'] as num).toDouble();
        final pct = target <= 0 ? 0 : ((next * 100) / target).round().clamp(0, 100);
        return {...g, 'currentValue': next, 'progressPercent': pct, 'status': next >= target ? 'COMPLETED' : 'ACTIVE'};
      }
      return g;
    }).toList();
    state = AsyncValue.data(cur.copyWith(goals: updated));
  }

  Future<void> deleteGoal(String id) async {
    final cur = state.valueOrNull;
    if (cur == null) return;
    if (!_demo) {
      await _dio.delete('/goals/$id');
      await refresh();
      return;
    }
    state = AsyncValue.data(cur.copyWith(goals: cur.goals.where((g) => g['id'] != id).toList()));
  }

  Future<void> addDemoDocument(String title, String category, String fileName, int size, String? expiryDate) async {
    final cur = state.valueOrNull;
    if (cur == null) return;
    final doc = {
      'id': 'doc-${DateTime.now().millisecondsSinceEpoch}',
      'title': title,
      'category': category,
      'fileName': fileName,
      'fileSize': size,
      'expiryDate': expiryDate,
      'aiSummary': null,
    };
    state = AsyncValue.data(cur.copyWith(documents: [doc, ...cur.documents]));
  }

  Future<String?> downloadDocumentPreview(String docId) async {
    if (_demo) return null;
    try {
      final res = await _dio.get<List<int>>('/documents/$docId/download',
          options: Options(responseType: ResponseType.bytes));
      final bytes = res.data;
      if (bytes == null || bytes.isEmpty) return null;
      return String.fromCharCodes(bytes.take(800));
    } catch (_) {
      return null;
    }
  }

  Future<void> summarizeDocument(String docId, {bool consentGranted = true}) async {
    final cur = state.valueOrNull;
    if (cur == null) return;
    if (!_demo) {
      await _dio.post('/documents/$docId/summarize', queryParameters: {'consentGranted': consentGranted});
      await refresh();
      return;
    }
    final updated = cur.documents.map((d) {
      if (d['id'] == docId) {
        return {
          ...d,
          'aiSummary':
              'AI Summary for ${d['title']} (${d['category']}): Verified and encrypted in LifeOS Vault. ${d['expiryDate'] != null ? 'Expiry alert scheduled before ${d['expiryDate']}.' : 'No expiration date detected.'}',
        };
      }
      return d;
    }).toList();
    state = AsyncValue.data(cur.copyWith(documents: updated));
  }

  Future<void> deleteDocument(String docId) async {
    final cur = state.valueOrNull;
    if (cur == null) return;
    if (!_demo) {
      await _dio.delete('/documents/$docId');
      await refresh();
      return;
    }
    state = AsyncValue.data(cur.copyWith(documents: cur.documents.where((d) => d['id'] != docId).toList()));
  }

  Future<void> createReminder(String title, String notes, String recurrence, DateTime remindAt) async {
    final cur = state.valueOrNull;
    if (cur == null) return;
    if (!_demo) {
      await _dio.post('/reminders', data: {
        'title': title,
        'notes': notes,
        'recurrence': recurrence,
        'remindAt': remindAt.toUtc().toIso8601String(),
      });
      await refresh();
      return;
    }
    final rem = {
      'id': 'rem-${DateTime.now().millisecondsSinceEpoch}',
      'title': title,
      'notes': notes,
      'recurrence': recurrence,
      'remindAt': remindAt.toIso8601String(),
      'status': 'ACTIVE',
    };
    state = AsyncValue.data(cur.copyWith(reminders: [rem, ...cur.reminders]));
  }

  Future<void> snoozeReminder(String id, int minutes) async {
    final cur = state.valueOrNull;
    if (cur == null) return;
    if (!_demo) {
      await _dio.post('/reminders/$id/snooze', data: {'minutes': minutes});
      await refresh();
      return;
    }
    final updated = cur.reminders.map((r) {
      if (r['id'] == id) {
        final next = DateTime.now().add(Duration(minutes: minutes)).toIso8601String();
        return {...r, 'remindAt': next, 'status': 'ACTIVE'};
      }
      return r;
    }).toList();
    state = AsyncValue.data(cur.copyWith(reminders: updated));
  }

  Future<void> completeReminder(String id) async {
    final cur = state.valueOrNull;
    if (cur == null) return;
    if (!_demo) {
      await _dio.patch('/reminders/$id', data: {'status': 'COMPLETED'});
      await refresh();
      return;
    }
    final updated = cur.reminders.map((r) => r['id'] == id ? {...r, 'status': 'COMPLETED'} : r).toList();
    state = AsyncValue.data(cur.copyWith(reminders: updated));
  }

  Future<void> deleteReminder(String id) async {
    final cur = state.valueOrNull;
    if (cur == null) return;
    if (!_demo) {
      await _dio.delete('/reminders/$id');
      await refresh();
      return;
    }
    state = AsyncValue.data(cur.copyWith(reminders: cur.reminders.where((r) => r['id'] != id).toList()));
  }

  Future<void> createFamilyGroup(String name) async {
    final cur = state.valueOrNull;
    if (cur == null) return;
    if (!_demo) {
      await _dio.post('/family/groups', data: {'name': name});
      await refresh();
      return;
    }
    final g = {
      'id': 'fam-${DateTime.now().millisecondsSinceEpoch}',
      'name': name,
      'ownerId': cur.profile['id'],
      'members': [
        {
          'id': 'm-${DateTime.now().millisecondsSinceEpoch}',
          'invitedEmail': cur.profile['email'],
          'role': 'OWNER',
          'status': 'ACCEPTED',
          'canViewDocuments': true,
          'canEditTasks': true,
        }
      ],
    };
    state = AsyncValue.data(cur.copyWith(familyGroups: [g, ...cur.familyGroups]));
  }

  Future<void> inviteFamilyMember(String groupId, String email, String role, bool canViewDocs, bool canEditTasks) async {
    final cur = state.valueOrNull;
    if (cur == null) return;
    if (!_demo) {
      await _dio.post('/family/groups/$groupId/invite', data: {
        'email': email,
        'role': role,
        'canViewDocuments': canViewDocs,
        'canEditTasks': canEditTasks,
      });
      await refresh();
      return;
    }
    final updated = cur.familyGroups.map((g) {
      if (g['id'] == groupId) {
        final members = List<Map<String, dynamic>>.from(g['members'] ?? []);
        members.add({
          'id': 'm-${DateTime.now().millisecondsSinceEpoch}',
          'invitedEmail': email,
          'role': role,
          'status': 'PENDING',
          'canViewDocuments': canViewDocs,
          'canEditTasks': canEditTasks,
        });
        return {...g, 'members': members};
      }
      return g;
    }).toList();
    state = AsyncValue.data(cur.copyWith(familyGroups: updated));
  }

  Future<void> toggleFamilyDocPermission(String memberId, bool currentVal) async {
    final cur = state.valueOrNull;
    if (cur == null) return;
    if (!_demo) {
      await _dio.patch('/family/members/$memberId/permissions', data: {'canViewDocuments': !currentVal});
      await refresh();
      return;
    }
    final updated = cur.familyGroups.map((g) {
      final members = List<Map<String, dynamic>>.from(g['members'] ?? []).map((m) {
        if (m['id'] == memberId) return {...m, 'canViewDocuments': !currentVal};
        return m;
      }).toList();
      return {...g, 'members': members};
    }).toList();
    state = AsyncValue.data(cur.copyWith(familyGroups: updated));
  }

  Future<void> acceptInvite(String token) async {
    final cur = state.valueOrNull;
    if (cur == null) return;
    if (!_demo) {
      await _dio.post('/family/invitations/$token/accept');
      await refresh();
      return;
    }
    final inv = cur.pendingInvites.firstWhere((i) => i['inviteToken'] == token, orElse: () => {});
    final remaining = cur.pendingInvites.where((i) => i['inviteToken'] != token).toList();
    final newGroup = {
      'id': 'fam-${DateTime.now().millisecondsSinceEpoch}',
      'name': inv['groupName'] ?? 'Shared Household',
      'ownerId': 'other-owner',
      'members': [
        {'id': 'm-self', 'invitedEmail': cur.profile['email'], 'role': inv['role'] ?? 'EDITOR', 'status': 'ACCEPTED', 'canViewDocuments': true, 'canEditTasks': true},
      ],
    };
    state = AsyncValue.data(cur.copyWith(pendingInvites: remaining, familyGroups: [...cur.familyGroups, newGroup]));
  }

  Future<void> updateProfileName(String newName) async {
    final cur = state.valueOrNull;
    if (cur == null || newName.trim().isEmpty) return;
    if (!_demo) {
      final res = await _dio.put('/auth/profile', data: {'fullName': newName.trim()});
      state = AsyncValue.data(cur.copyWith(profile: Map<String, dynamic>.from(res.data)));
      return;
    }
    state = AsyncValue.data(cur.copyWith(profile: {...cur.profile, 'fullName': newName.trim()}));
  }

  Future<void> updatePreferences(Map<String, dynamic> prefs) async {
    final cur = state.valueOrNull;
    if (cur == null) return;
    if (!_demo) {
      final res = await _dio.put('/preferences', data: prefs);
      state = AsyncValue.data(cur.copyWith(preferences: Map<String, dynamic>.from(res.data)));
      return;
    }
    state = AsyncValue.data(cur.copyWith(preferences: prefs));
  }

  Future<void> applyDemoAiProposal(Map<String, dynamic> proposal) async {
    final cur = state.valueOrNull;
    if (cur == null) return;
    final payload = Map<String, dynamic>.from(proposal['payload'] ?? {});
    final actionType = proposal['actionType']?.toString() ?? '';

    if (actionType == 'CREATE_LIFE_EVENT_WITH_TASKS') {
      final evId = 'ev-${DateTime.now().millisecondsSinceEpoch}';
      final ev = {
        'id': evId,
        'title': payload['eventTitle'] ?? 'AI Planned Event',
        'description': payload['eventDescription'] ?? 'Created with LifeOS AI',
        'category': payload['category'] ?? 'PERSONAL',
        'status': 'IN_PROGRESS',
        'targetDate': DateTime.now().add(const Duration(days: 21)).toIso8601String(),
        'progressPercent': 0,
      };
      final rawTasks = List<Map<String, dynamic>>.from(
        (payload['tasks'] as List? ?? []).map((e) => Map<String, dynamic>.from(e)),
      );
      final newTasks = rawTasks.asMap().entries.map((entry) => {
            'id': 't-${DateTime.now().millisecondsSinceEpoch}-${entry.key}',
            'lifeEventId': evId,
            'title': entry.value['title'] ?? '',
            'priority': entry.value['priority'] ?? 'MEDIUM',
            'status': 'TODO',
            'aiGenerated': true,
            'dueAt': DateTime.now().add(Duration(days: entry.key + 1)).toIso8601String(),
          });
      state = AsyncValue.data(cur.copyWith(
        lifeEvents: [ev, ...cur.lifeEvents],
        tasks: [...newTasks, ...cur.tasks],
      ));
    } else if (actionType == 'CREATE_REMINDER') {
      await createReminder(
        payload['reminderTitle'] ?? 'AI Reminder',
        'Scheduled by LifeOS AI',
        payload['recurrence'] ?? 'NONE',
        DateTime.now().add(const Duration(days: 1)),
      );
    } else if (actionType == 'CREATE_TASKS') {
      final rawTasks = List<Map<String, dynamic>>.from(
        (payload['tasks'] as List? ?? []).map((e) => Map<String, dynamic>.from(e)),
      );
      for (final t in rawTasks) {
        await createTask(t['title'] ?? 'AI Task', priority: t['priority'] ?? 'HIGH');
      }
    }
  }
}
