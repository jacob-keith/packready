// Automatic FlutterFlow imports
import '/backend/backend.dart';
import '/backend/schema/structs/index.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/app_events/index.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/actions/index.dart'; // Imports other custom actions
import '/flutter_flow/custom_functions.dart'; // Imports custom functions
import 'package:flutter/material.dart' hide RepeatMode;
// Begin custom action code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import '/custom_code/actions/check_demo_access.dart';
import '/custom_code/actions/open_pack_ready_tab.dart' show packReadyAiContext;

import '/custom_code/actions/index.dart';
import '/flutter_flow/custom_functions.dart';

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart'
    show GZipDecoder, GZipEncoder, getAdler32, getCrc32;
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuth;
import 'package:uuid/uuid.dart';

import '/index.dart' show PackReadyAiConfirmationWidget;
import '/components/pack_ready_ai_tutorial_widget.dart';
import '/components/pack_ready_ai_undo_conflict_widget.dart';
import '/custom_code/actions/calendar_studio.dart'
    show
        calendarActivityEnd,
        effectiveCalendarActivityDate,
        calendarAllowsOccurrence,
        calendarPackingStart;
import '/custom_code/actions/generate_ai_editor_draft.dart'
    show packReadyCalendarSource;
import '/custom_code/actions/load_pack_ready_calendar_events.dart'
    show CalendarSync, packReadyDemoCalendar;
import '/custom_code/actions/save_packing_list.dart'
    show packingListCreationData, packingReminderAt;
import '/custom_code/actions/write_pack_ready_reminder.dart';

Future<PackReadyAiReplyStruct> packReadyAiWorkspaceAction(
  BuildContext context,
  String operation,
  String input,
) async {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  bool current() =>
      context.mounted && uid == FirebaseAuth.instance.currentUser?.uid;

  PackReadyAiReplyStruct error(String message) =>
      PackReadyAiReplyStruct(error: message, ownerUid: uid);
  if (uid == null) return error('Sign in to use PackReady AI.');
  final user = FirebaseFirestore.instance.collection('users').doc(uid);
  final auth = FirebaseAuth.instance;

  final Object page = ModalRoute.of(context) ?? context;
  if (_intentPages[page]?.uid != uid) _intentPages[page] = _IntentMemory(uid);
  final memory = _intentPages[page]!;
  var sameSession = true;
  final subscription = auth.authStateChanges().listen((active) {
    if (active?.uid != uid) sameSession = false;
  });
  bool active() => sameSession && current();
  void status(String value) {
    if (active()) {
      FFAppState().update(() => FFAppState().packReadyAiProgress = value);
    }
  }

  PackReadyAiReplyStruct reply(
    List<_AiTurnRecord> turns, {
    bool clearPrompt = false,
    bool tutorialSeen = true,
  }) =>
      PackReadyAiReplyStruct(
        ownerUid: uid,
        clearPrompt: clearPrompt,
        tutorialSeen: tutorialSeen,
        hasHistory: true,
        turns: turns.map(memory.card).toList(),
      );

  try {
    switch (operation) {
      case 'tutorial':
      case 'firstTutorial':
        await showDialog<bool>(
          context: context,
          barrierColor: const Color(0xb8000000),
          builder: (_) => const Dialog(
            insetPadding: EdgeInsets.symmetric(
              horizontal: 18,
              vertical: 28,
            ),
            backgroundColor: Colors.transparent,
            child: PackReadyAiTutorialWidget(),
          ),
        );
        if (operation == 'firstTutorial' && active()) {
          await user.set({_aiTutorialField: true}, SetOptions(merge: true));
        }
        return PackReadyAiReplyStruct();
      case 'load':
        final state = await _loadAiUserState(user);
        if (active()) memory.load(state.turns);
        return active()
            ? reply(state.turns, tutorialSeen: state.tutorialSeen)
            : PackReadyAiReplyStruct();
      case 'run':
        if (!await checkDemoAccess(context, 'ai', '') || !active()) {
          // The access helper already presented the specific reason.
          return PackReadyAiReplyStruct();
        }
        final prompt = input.trim();
        if (prompt.isEmpty) return PackReadyAiReplyStruct();
        if (prompt.length > 500) {
          return error('Keep your request under 500 characters.');
        }
        FocusScope.of(context).unfocus();
        if (RegExp(
                r'^(?:(?:can|could|would) you )?(?:please )?(?:undo|revert)(?: (?:that|it|(?:my |the )?(?:last|most recent)(?: (?:change|request|action|edit))?))?(?: please)?[.!?]*$',
                caseSensitive: false)
            .hasMatch(prompt)) {
          final recent = (await _loadAiUserState(user)).turns.firstOrNull;
          if (!active()) return PackReadyAiReplyStruct();
          if (recent == null || recent.undone || recent.mutations.isEmpty) {
            return error(
                'There is no latest AI change to undo. Use the Undo button on an earlier request to choose it.');
          }
          final changes = [
            for (final mutation in recent.mutations)
              _PlanChange(
                  mutation.kind == 'create'
                      ? 'Delete'
                      : mutation.kind == 'delete'
                          ? 'Create'
                          : 'Update',
                  mutation.name,
                  'Undo · ' + recent.prompt,
                  [
                    if (mutation.kind == 'create')
                      'Remove the created list'
                    else if (mutation.kind == 'delete')
                      'Restore the deleted list'
                    else
                      'Restore the previous version',
                    if (mutation.collection == 'packingLists') reminderStale,
                  ])
          ];
          final accepted = await Navigator.of(context).push<bool>(
            MaterialPageRoute(
                builder: (_) =>
                    PackReadyAiConfirmationWidget(plan: _reviewPlan(changes))),
          );
          if (accepted != true || !active()) return PackReadyAiReplyStruct();
          await _undoAiTurn(context, user, recent, active);
          if (!active()) return PackReadyAiReplyStruct();
          final refreshed = await _loadAiUserState(user);
          if (!active()) return PackReadyAiReplyStruct();
          memory.load(refreshed.turns);
          if (refreshed.turns.any((t) => t.id == recent.id && t.undone)) {
            final card = memory.cards[recent.id];
            if (card != null) {
              card.undone = true;
              card.undoable = false;
            }
          }
          return PackReadyAiReplyStruct(ownerUid: uid);
        }
        status('Reading your calendars, activities, and templates…');
        final turn =
            await _runPackReadyOrchestrator(user, prompt, status, active, (
          changes,
        ) async {
          if (!active()) return false;
          final accepted = await Navigator.of(context).push<bool>(
            MaterialPageRoute(
              builder: (_) =>
                  PackReadyAiConfirmationWidget(plan: _reviewPlan(changes)),
            ),
          );
          return accepted == true && active();
        }, memory);
        if (turn == null || !active()) return PackReadyAiReplyStruct();
        if (turn.mutations.isNotEmpty) memory.load([turn]);
        await _queueTurnReminders(context, user, turn, undo: false);
        if (!active()) return PackReadyAiReplyStruct();
        if (turn.mutations.isEmpty) {
          return error(turn.summary);
        }
        return PackReadyAiReplyStruct(
          ownerUid: uid,
          clearPrompt: true,
          latestTurn: memory.card(turn),
        );
      case 'undo':
        if (!await checkDemoAccess(context, 'ai', '') || !active()) {
          // The access helper already presented the specific reason.
          return PackReadyAiReplyStruct();
        }
        final state = await _loadAiUserState(user);
        if (!active()) return PackReadyAiReplyStruct();
        final turn = state.turns.where((turn) => turn.id == input).firstOrNull;
        if (turn != null && !turn.undone && turn.mutations.isNotEmpty) {
          await _undoAiTurn(context, user, turn, active);
        }
        if (!active()) return PackReadyAiReplyStruct();
        final refreshed = await _loadAiUserState(user);
        if (!active()) return PackReadyAiReplyStruct();
        memory.load(refreshed.turns);
        return reply(refreshed.turns);
      default:
        throw ArgumentError.value(operation);
    }
  } on FirebaseFunctionsException catch (failure) {
    return active()
        ? error(switch (failure.code) {
            'not-found' => 'The PackReady AI planner is unavailable.',
            'unauthenticated' => 'Sign in to use PackReady AI.',
            'deadline-exceeded' => 'PackReady AI timed out. Try again.',
            _ => failure.message ?? 'PackReady AI could not finish. Try again.',
          })
        : PackReadyAiReplyStruct();
  } catch (_) {
    return active()
        ? error(switch (operation) {
            'load' => 'Could not load AI history. Try again.',
            'undo' => 'Could not undo that request. Try again.',
            _ => 'PackReady AI could not finish. Try again.',
          })
        : PackReadyAiReplyStruct();
  } finally {
    if (operation == 'run') status('');
    await subscription.cancel();
  }
}

PackReadyAiHistoryCardStruct _historyCard(_AiTurnRecord turn) =>
    PackReadyAiHistoryCardStruct(
      turnId: turn.id,
      prompt: turn.prompt,
      summary: turn.summary,
      timeLabel: DateFormat(
        'MMM d · h:mm a',
      ).format(DateTime.fromMillisecondsSinceEpoch(turn.createdAtMs)),
      undone: turn.undone,
      undoable: turn.mutations.isNotEmpty && !turn.undone,
      lines: [
        for (final line in turn.lines)
          PackReadyAiResultLineStruct(kind: line.kind, text: line.text),
      ],
    );

PackReadyAiPlanStruct _reviewPlan(List<_PlanChange> changes) {
  final planned = changes.where((change) => !change.isSkipped).toList();
  final links = planned.where((change) => change.target != null).toList();
  final adds = planned.where((change) => change.isAdd).length;
  final deletes = planned.where((change) => change.isDelete).length;
  final edits = planned.length - adds - deletes;
  final attaches = links.where((change) => !change.isUnlink).length;
  return PackReadyAiPlanStruct(
    hasChanges: planned.isNotEmpty,
    title: planned.isEmpty
        ? 'All matched events are already linked'
        : links.isEmpty
            ? 'Review your changes'
            : 'See what goes where',
    description: planned.isEmpty
        ? 'There are no activities to create.'
        : deletes > 0
            ? 'Apply removes $deletes ${deletes == 1 ? 'list' : 'lists'}. Check the dates and scope below.'
            : attaches == 0
                ? '${planned.length} planned ${planned.length == 1 ? 'change' : 'changes'}.'
                : '$attaches ${attaches == 1 ? 'checklist will be applied' : 'checklists will be applied'} to activities.',
    addLabel: '+$adds Add',
    editLabel: '~$edits Edit',
    deleteLabel: '−$deletes Delete',
    links: links.map(_reviewCard).toList(),
    otherChanges: planned
        .where((change) => change.target == null)
        .map(_reviewCard)
        .toList(),
    skipped:
        changes.where((change) => change.isSkipped).map(_reviewCard).toList(),
  );
}

PackReadyAiChangeStruct _reviewCard(_PlanChange change) {
  final isLink = change.target != null;
  final dates = change.occurrences;
  final occurrence = _occurrenceLabel(dates);
  final scope = [
    if (change.scope.isNotEmpty) change.scope,
    if (!isLink && occurrence.isNotEmpty) occurrence,
  ].join('\n');
  final targetScope = [
    if ((change.targetScope ?? '').isNotEmpty) change.targetScope!,
    if (occurrence.isNotEmpty) occurrence,
  ].join('\n');
  return PackReadyAiChangeStruct(
    title: change.title,
    scope: scope,
    actionLabel: change.isSkipped ? change.action : change.action.toUpperCase(),
    tone: change.isDelete
        ? 'delete'
        : change.isSkipped
            ? 'skipped'
            : change.action == 'Update' || change.isUnlink
                ? 'edit'
                : 'add',
    glyph: change.icon,
    targetTitle: change.target,
    targetScope: targetScope,
    itemCountLabel: _itemCount(change.details.length),
    connector: change.isUnlink ? 'removes from' : 'applies to',
    details: change.details.isEmpty ? ['No checklist items'] : change.details,
    dates: dates.length < 2 ? [] : dates.map(_reviewWhen).toList(),
  );
}

Future<void> _undoAiTurn(
  BuildContext context,
  DocumentReference<Map<String, dynamic>> user,
  _AiTurnRecord turn,
  bool Function() active,
) async {
  final db = user.firestore;
  final inspections = await Future.wait(
    turn.mutations.map((mutation) async {
      final ref = db.doc(
        '${user.path}/${mutation.collection}/${mutation.docId}',
      );
      final live = (await _readServerDoc(ref)).data();
      final hash = _docFingerprint(live);
      final conflict = switch (mutation.kind) {
        'create' => live != null && hash != mutation.afterHash,
        'delete' => live != null,
        'edit' => live == null || hash != mutation.afterHash,
        _ => false,
      };
      return (
        mutation: mutation,
        ref: ref,
        hash: hash,
        conflict: conflict,
        name: _docDisplayName(live) ?? mutation.name,
      );
    }),
  );
  if (!active() || !context.mounted) return;
  final names = inspections
      .where((item) => item.conflict)
      .map((item) => item.name)
      .toSet();
  if (names.isNotEmpty) {
    final label = names.length == 1 ? 'list' : 'lists';
    final accepted = await showDialog<bool>(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: PackReadyAiUndoConflictWidget(
          title: 'Revert edited $label?',
          message:
              'You edited ${names.join(', ')} since then. Revert or keep your edits?',
        ),
      ),
    );
    if (accepted != true || !active()) return;
  }

  await db.runTransaction((transaction) async {
    final owner =
        (await transaction.get(user)).data() ?? const <String, dynamic>{};
    _checkReviewAccess(owner, active);
    final saved = (owner[_aiHistoryRecordsField] as Map?)?[turn.id];
    final legacy = owner[_aiHistoryField];
    final current = saved is Blob
        ? _AiTurnRecord.fromJson(_decodeAiBlob(saved))
        : legacy is Blob
            ? (_decodeAiBlob(legacy) as List)
                .map(_AiTurnRecord.fromJson)
                .whereType<_AiTurnRecord>()
                .where((t) => t.id == turn.id)
                .firstOrNull
            : null;
    if (current?.undone == true) return;
    if (current == null ||
        jsonEncode(current.toJson()) != jsonEncode(turn.toJson())) {
      throw FirebaseFunctionsException(
          code: 'aborted', message: 'This Undo changed. Reload AI history.');
    }
    final lives = await Future.wait([
      for (final item in inspections) transaction.get(item.ref),
    ]);
    if (!active()) return;
    for (final (index, item) in inspections.indexed) {
      if (_docFingerprint(lives[index].data()) != item.hash) {
        throw StateError('A list changed while reviewing Undo.');
      }
    }
    for (final (index, item) in inspections.indexed) {
      final mutation = item.mutation;
      if (mutation.kind == 'create') {
        transaction.delete(item.ref);
      } else if (mutation.before != null) {
        final restored = _decodeFs(mutation.before, db) as Map<String, dynamic>;
        final live = lives[index].data();
        // Keep known receipts without treating an unknown legacy due as unsent.
        final due = _localInstant(restored['reminderTime']);
        if (mutation.collection == 'packingLists' &&
            live != null &&
            (restored.containsKey('reminderQueuedMs') ||
                reminderReceipts(live).isNotEmpty &&
                    (due == null ||
                        !due.isAfter(DateTime.now()) ||
                        reminderReceipts(live)
                            .contains(due.millisecondsSinceEpoch)))) {
          restored['reminderQueuedMs'] = {
            ...reminderReceipts(restored),
            ...reminderReceipts(live),
          }.toList();
        }
        transaction.set(item.ref, restored);
      }
    }
    transaction.set(
      user,
      _aiTurnWrite(turn.copyWith(undone: true)),
      SetOptions(merge: true),
    );
  });
  if (active()) await _queueTurnReminders(context, user, turn, undo: true);
}

Future<void> _queueTurnReminders(
    BuildContext context, DocumentReference user, _AiTurnRecord turn,
    {required bool undo}) async {
  final refs = <DocumentReference>[];
  var deleted = false;
  for (final m in turn.mutations) {
    if (m.collection != 'packingLists') continue;
    if (m.kind == (undo ? 'create' : 'delete')) {
      deleted = true;
    } else {
      refs.add(user.firestore.doc('${user.path}/packingLists/${m.docId}'));
    }
  }
  if (deleted) showReminderWarning(context, reminderStale);
  await reconcileReminders(context, refs);
}

const _aiHistoryField = 'aiTurnHistory';
const _aiTutorialField = 'aiTutorialSeen';
const _aiHistoryRecordsField = 'aiTurnHistoryRecords';

String _orchClip(String text, int limit) {
  final trimmed = text.trim();
  return trimmed.length <= limit ? trimmed : trimmed.substring(0, limit);
}

DateTime _orchDay(DateTime d) => DateTime(d.year, d.month, d.day);

DateTime? _orchEventStart(PackReadyCalendarEventStruct ev) {
  final parsed = DateTime.tryParse(ev.start);
  if (parsed == null) return null;
  if (ev.allDay) {
    final date = ev.start.length == 10 ? parsed : parsed.toUtc();
    return DateTime(date.year, date.month, date.day);
  }
  return parsed.toLocal();
}

DateTime? _orchEventEnd(PackReadyCalendarEventStruct ev, DateTime start) {
  final parsed = DateTime.tryParse(ev.end);
  if (parsed == null) return null;
  if (ev.allDay) {
    final date = ev.end.length == 10 ? parsed : parsed.toUtc();
    final end = DateTime(date.year, date.month, date.day);
    return end.isAfter(start) ? end : _dayAfter(start);
  }
  return parsed.toLocal();
}

String _orchCalendarEventKey(
  PackReadyCalendarEventStruct event, {
  required bool series,
}) {
  final base = series && event.seriesId.isNotEmpty
      ? 'series:${event.seriesId}'
      : 'event:${event.id}';
  return event.calendarId.isNotEmpty && event.provider != 'demo'
      ? '${event.calendarId}:$base'
      : base;
}

bool _matchesCalendarLink(
  PackReadyCalendarEventStruct event,
  Map<String, dynamic> data, {
  List<int>? ruleWeekdays,
}) {
  final source = data['calendarSource'];
  final calendar = data['calendarId'];
  if ((source is String && source.isNotEmpty && source != event.provider) ||
      (calendar is String &&
          calendar.isNotEmpty &&
          calendar != event.calendarId)) {
    return false;
  }
  final key = data['calendarEventKey'] as String? ?? '';
  if (event.seriesId.isNotEmpty &&
      (key == _orchCalendarEventKey(event, series: true) ||
          key == 'series:${event.seriesId}')) {
    final weekdays = (data['calendarWeekdays'] as List? ?? const [])
        .whereType<num>()
        .where((day) => day >= 1 && day <= 7)
        .map((day) => day.toInt())
        .toSet();
    if (ruleWeekdays != null) {
      return weekdays.isEmpty ||
          ruleWeekdays.isEmpty ||
          ruleWeekdays.any(weekdays.contains);
    }
    final start = _orchEventStart(event);
    return start != null && calendarAllowsOccurrence(data, start);
  }
  return ruleWeekdays == null &&
      event.id.isNotEmpty &&
      (key == _orchCalendarEventKey(event, series: false) ||
          key == 'event:${event.id}' ||
          (key.isEmpty && data['calendarEventId'] == event.id));
}

Future<QuerySnapshot> _readActivities(DocumentReference user) =>
    PackingListsRecord.collection(
      user,
    ).get(const GetOptions(source: Source.server));

// ---------------------------------------------------------------------------
// Lossless Firestore Document Codec, Fingerprinting, & Surgical Turn Journal
// ---------------------------------------------------------------------------

Object? _encodeFs(Object? value) {
  if (value == null || value is bool || value is num || value is String) {
    return value;
  }
  if (value is Timestamp) {
    return {'__tsUs': value.microsecondsSinceEpoch};
  }
  if (value is DateTime) {
    return {'__tsUs': Timestamp.fromDate(value).microsecondsSinceEpoch};
  }
  if (value is DocumentReference) {
    return {'__ref': value.path};
  }
  if (value is List) {
    return [for (final item in value) _encodeFs(item)];
  }
  if (value is Map) {
    final keys = value.keys.map((k) => k.toString()).toList()..sort();
    return {for (final k in keys) k: _encodeFs(value[k])};
  }
  return value.toString();
}

Object? _decodeFs(Object? value, FirebaseFirestore db) {
  if (value == null || value is bool || value is num || value is String) {
    return value;
  }
  if (value is List) {
    return [for (final item in value) _decodeFs(item, db)];
  }
  if (value is Map) {
    if (value.length == 1 && value['__tsUs'] is num) {
      return Timestamp.fromMicrosecondsSinceEpoch(
        (value['__tsUs'] as num).toInt(),
      );
    }
    if (value.length == 1 && value['__ref'] is String) {
      return db.doc(value['__ref'] as String);
    }
    return <String, dynamic>{
      for (final entry in value.entries)
        entry.key.toString(): _decodeFs(entry.value, db),
    };
  }
  return value;
}

/// Deterministic dart2js-safe fingerprint of an already-encoded Firestore map.
String _fingerprintEncoded(Map<String, dynamic> encoded) {
  final bytes = utf8.encode(jsonEncode(encoded));
  final fwd = getCrc32(bytes).toRadixString(16);
  final rev = getCrc32(bytes.reversed.toList()).toRadixString(16);
  final adler = getAdler32(bytes).toRadixString(16);
  return '${bytes.length}:$fwd:$rev:$adler';
}

String? _docFingerprint(Map<String, dynamic>? raw) {
  if (raw == null) return null;
  final encoded = _encodeFs(raw) as Map<String, dynamic>;
  encoded.remove('reminderQueuedMs');
  return _fingerprintEncoded(encoded);
}

String? _docDisplayName(Map<String, dynamic>? raw) {
  if (raw == null) return null;
  final trip = raw['tripName'];
  if (trip is String && trip.trim().isNotEmpty) return _orchClip(trip, 72);
  final name = raw['name'];
  if (name is String && name.trim().isNotEmpty) return _orchClip(name, 72);
  return null;
}

Future<DocumentSnapshot<Map<String, dynamic>>> _readServerDoc(
  DocumentReference<Map<String, dynamic>> ref,
) async {
  try {
    return await ref.get(const GetOptions(source: Source.server));
  } catch (_) {
    return ref.get();
  }
}

class _OrchResultLine {
  const _OrchResultLine(this.kind, this.text);
  final String kind; // 'create' | 'edit' | 'delete'
  final String text;

  Map<String, dynamic> toJson() => {'k': kind, 't': text};

  static _OrchResultLine? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final k = raw['k'];
    final t = raw['t'];
    if (k is! String || t is! String || t.isEmpty) return null;
    return _OrchResultLine(k, t);
  }
}

class _AiDocMutation {
  const _AiDocMutation({
    required this.collection,
    required this.docId,
    required this.name,
    required this.kind,
    required this.before,
    required this.afterHash,
  });

  final String collection; // 'packingLists' | 'checklistTemplates'
  final String docId;
  final String name;
  final String kind; // 'create' | 'edit' | 'delete'
  final Map<String, dynamic>? before; // null iff kind == 'create'
  final String? afterHash; // null iff kind == 'delete'

  Map<String, dynamic> toJson() => {
        'c': collection,
        'id': docId,
        'n': name,
        'k': kind,
        if (before != null) 'b': before,
        if (afterHash != null) 'h': afterHash,
      };

  static _AiDocMutation? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final c = raw['c'];
    final id = raw['id'];
    final n = raw['n'];
    final k = raw['k'];
    if (c is! String ||
        (c != 'packingLists' && c != 'checklistTemplates') ||
        id.isEmpty ||
        id.contains('/') ||
        id == '.' ||
        id == '..' ||
        id.isEmpty ||
        k is! String ||
        (k != 'create' && k != 'edit' && k != 'delete')) {
      return null;
    }
    final b = raw['b'];
    final h = raw['h'];
    if ((k != 'create' && b is! Map) || (k != 'delete' && h is! String)) {
      return null;
    }
    return _AiDocMutation(
      collection: c,
      docId: id,
      name: n is String && n.isNotEmpty ? n : 'Untitled list',
      kind: k,
      before: b is Map ? Map<String, dynamic>.from(b) : null,
      afterHash: h is String ? h : null,
    );
  }
}

class _AiTurnRecord {
  const _AiTurnRecord({
    required this.id,
    required this.prompt,
    required this.summary,
    required this.createdAtMs,
    required this.undone,
    required this.lines,
    required this.mutations,
  });

  final String id;
  final String prompt;
  final String summary;
  final int createdAtMs;
  final bool undone;
  final List<_OrchResultLine> lines;
  final List<_AiDocMutation> mutations;

  _AiTurnRecord copyWith({bool? undone}) => _AiTurnRecord(
        id: id,
        prompt: prompt,
        summary: summary,
        createdAtMs: createdAtMs,
        undone: undone ?? this.undone,
        lines: lines,
        mutations: mutations,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'p': prompt,
        's': summary,
        'at': createdAtMs,
        if (undone) 'u': true,
        'l': [for (final line in lines) line.toJson()],
        'm': [for (final m in mutations) m.toJson()],
      };

  static _AiTurnRecord? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    final p = raw['p'];
    final s = raw['s'];
    final at = raw['at'];
    if (id is! String || p is! String || s is! String || at is! num) {
      return null;
    }
    final rawMutations = raw['m'] as List? ?? const [];
    final mutations = rawMutations
        .map(_AiDocMutation.fromJson)
        .whereType<_AiDocMutation>()
        .toList();
    if (mutations.length != rawMutations.length ||
        mutations.map((m) => '${m.collection}/${m.docId}').toSet().length !=
            mutations.length) {
      mutations.clear();
    }
    return _AiTurnRecord(
      id: id,
      prompt: p,
      summary: s,
      createdAtMs: at.toInt(),
      undone: raw['u'] == true,
      lines: [
        for (final item in raw['l'] as List? ?? const [])
          if (_OrchResultLine.fromJson(item) case final line?) line,
      ],
      mutations: mutations,
    );
  }
}

// Stage document writes independently of the grouped confirmation cards.
void _checkReviewAccess(Map<String, dynamic>? data, bool Function() active) {
  final expiry = data?['subscriptionExpiresAt'];
  if (!active() ||
      data?['aiSuggestionsEnabled'] != true ||
      !['monthly', 'yearly'].contains(data?['subscriptionPlan']) ||
      expiry is! Timestamp ||
      !expiry.toDate().isAfter(DateTime.now())) {
    throw FirebaseFunctionsException(
        code: 'aborted',
        message: 'AI access changed. Check your settings and try again.');
  }
}

class _TurnJournal {
  _TurnJournal(this.snapshot);
  final _OrchSnapshot snapshot;
  final explicitReminders = <String>{};
  final calendarConflicts = <bool Function(Map<String, dynamic>)>[];
  final writes = <String,
      ({
    DocumentReference<Map<String, dynamic>> ref,
    Map<String, dynamic>? patch,
  })>{};

  void stage(
    DocumentReference ref,
    String kind,
    Map<String, dynamic> Function(Map<String, dynamic>) fields,
  ) {
    final activity = ref.parent.id == 'packingLists';
    final live = activity
        ? snapshot.activitiesById[ref.id]?.snapshotData
        : snapshot.templatesById[ref.id]?.snapshotData;
    final previous = writes[ref.path];
    if ((kind == 'create') != (live == null) ||
        (previous != null && (kind == 'delete' || previous.patch == null))) {
      throw FirebaseFunctionsException(
          code: 'aborted',
          message:
              'These steps conflict on the same list. Nothing was applied.');
    }
    final patch = kind == 'delete'
        ? null
        : <String, dynamic>{...?previous?.patch, ...fields(live ?? const {})};
    writes[ref.path] = (ref: ref.firestore.doc(ref.path), patch: patch);
    // Only this request's working maps evolve. Original fingerprints stay fixed.
    if (patch == null) {
      if (activity) {
        snapshot.activitiesById.remove(ref.id);
      } else {
        snapshot.templatesById.remove(ref.id);
      }
    } else {
      final projected = <String, dynamic>{...?live, ...patch};
      if (activity) {
        var record = PackingListsRecord.getDocumentFromData(projected, ref);
        final lead = projected['reminderLeadMinutes'];
        if (live != null && lead is int) {
          final skipped = skippedReminderDeparture(record);
          final start = record.leaveDate;
          if (skipped || (patch.containsKey('leaveDate') && start != null)) {
            // A later reminder step must see the new departure's automatic due.
            patch['reminderTime'] = projected['reminderTime'] =
                skipped ? null : packingReminderAt(start!, lead);
            record = PackingListsRecord.getDocumentFromData(projected, ref);
          }
        }
        snapshot.activitiesById[ref.id] = record;
      } else {
        snapshot.templatesById[ref.id] =
            ChecklistTemplatesRecord.getDocumentFromData(projected, ref);
      }
    }
  }

  Future<_AiTurnRecord> apply(
    DocumentReference user,
    _AiTurnRecord Function(List<_AiDocMutation>) turnFor,
    Map<String, String?> originals,
    bool Function() active,
  ) =>
      user.firestore.runTransaction((tx) async {
        final owner = (await tx.get(user.firestore.doc(user.path))).data();
        _checkReviewAccess(owner, active);
        if (calendarConflicts.isNotEmpty) {
          final current = await _readActivities(user);
          for (final doc in current.docs) {
            final pending = writes[doc.reference.path];
            if (pending != null && pending.patch == null) continue;
            final data = <String, dynamic>{
              ...doc.data() as Map<String, dynamic>,
              ...?pending?.patch,
            };
            if (calendarConflicts.any((conflicts) => conflicts(data))) {
              throw FirebaseFunctionsException(
                code: 'aborted',
                message:
                    'A calendar activity was linked while you reviewed this plan. Run your request again to review the current links.',
              );
            }
          }
        }
        final entries = writes.values.toList();
        final before = await Future.wait([
          for (final entry in entries)
            tx.get(entry.ref).then((snapshot) => snapshot.data()),
        ]);
        if (!active()) throw StateError('Session changed');
        final mutations = <_AiDocMutation>[];
        for (final (index, entry) in entries.indexed) {
          final old = before[index];
          if (_docFingerprint(old) != originals[entry.ref.path]) {
            throw FirebaseFunctionsException(
                code: 'aborted',
                message:
                    'A list changed during review. Nothing was applied. Run the request again.');
          }
          final patch = entry.patch;
          if (entry.ref.parent.id == 'packingLists' &&
              explicitReminders.contains(entry.ref.id)) {
            final due = _localInstant(patch?['reminderTime']);
            if (due != null && !due.isAfter(DateTime.now())) {
              throw FirebaseFunctionsException(
                code: 'aborted',
                message:
                    'That reminder time passed during review. Choose a future time. Nothing was applied.',
              );
            }
          }
          final after =
              patch == null ? null : <String, dynamic>{...?old, ...patch};
          if (entry.ref.parent.id == 'packingLists' &&
              after != null &&
              old != null) {
            // Preserve any transport receipts that arrived during Check Work.
            if (old.containsKey('reminderQueuedMs')) {
              after['reminderQueuedMs'] = old['reminderQueuedMs'];
            }
            for (final key in [
              'reminderTime',
              'reminderLeadMinutes',
              'reminderNote'
            ]) {
              if (entry.patch!.containsKey(key) && after[key] == null)
                after.remove(key);
            }
            final lead = after['reminderLeadMinutes'];
            final start = after['leaveDate'];
            if (lead is int &&
                skippedReminderDeparture(
                    PackingListsRecord.getDocumentFromData(after, entry.ref))) {
              // No matching replacement. Keep the series and lead for a future departure.
              after.remove('reminderTime');
            } else if (lead is int &&
                start is DateTime &&
                start != old['leaveDate']) {
              final next = packingReminderAt(start, lead);
              if (next == null) {
                after.remove('reminderTime');
              } else {
                after['reminderTime'] = next;
              }
            }
          }
          final afterHash = _docFingerprint(after);
          if (afterHash == _docFingerprint(old) ||
              (entry.ref.parent.id == 'checklistTemplates' &&
                  old != null &&
                  after != null &&
                  jsonEncode(_encodeFs(old['items'])) ==
                      jsonEncode(_encodeFs(after['items'])))) {
            throw FirebaseFunctionsException(
                code: 'aborted',
                message:
                    'A planned update would make no change. Nothing was applied.');
          }
          mutations.add(
            _AiDocMutation(
              collection: entry.ref.parent.id,
              docId: entry.ref.id,
              name: _docDisplayName(after) ?? _docDisplayName(old) ?? 'List',
              kind: old == null
                  ? 'create'
                  : after == null
                      ? 'delete'
                      : 'edit',
              before:
                  old == null ? null : _encodeFs(old) as Map<String, dynamic>,
              afterHash: afterHash,
            ),
          );
          if (after == null) {
            tx.delete(entry.ref);
          } else {
            tx.set(entry.ref, after);
          }
        }
        if (!active()) throw StateError('Session changed');
        final turn = turnFor(mutations);
        if (mutations.isNotEmpty) {
          tx.set(user, _aiTurnWrite(turn), SetOptions(merge: true));
        }
        return turn;
      });
}

Object? _decodeAiBlob(Blob raw) =>
    jsonDecode(utf8.decode(GZipDecoder().decodeBytes(raw.bytes)));

Map<String, dynamic> _aiTurnWrite(_AiTurnRecord turn) => {
      _aiHistoryRecordsField: {
        turn.id: Blob(
          Uint8List.fromList(
            GZipEncoder().encode(utf8.encode(jsonEncode(turn.toJson())))!,
          ),
        ),
      },
    };

Future<({bool tutorialSeen, List<_AiTurnRecord> turns})> _loadAiUserState(
  DocumentReference<Map<String, dynamic>> user,
) async {
  final snap = await user.get(const GetOptions(source: Source.server));
  final data = snap.data() ?? const <String, dynamic>{};
  final legacy = data[_aiHistoryField] as Blob?;
  final saved = data[_aiHistoryRecordsField] as Map<String, dynamic>?;
  final turns = <String, _AiTurnRecord>{
    if (legacy != null)
      for (final raw in _decodeAiBlob(legacy) as List)
        if (_AiTurnRecord.fromJson(raw) case final turn?) turn.id: turn,
    if (saved != null)
      for (final raw in saved.values)
        if (_AiTurnRecord.fromJson(_decodeAiBlob(raw as Blob)) case final turn?)
          turn.id: turn,
  }.values.toList()
    ..sort((a, b) => b.createdAtMs.compareTo(a.createdAtMs));
  return (tutorialSeen: data[_aiTutorialField] == true, turns: turns);
}

// ---------------------------------------------------------------------------
// Orchestrator Snapshot, Planner Call, & Action Execution
// ---------------------------------------------------------------------------

// A route owns the last accepted references and one unanswered question.
// Never put a draft, account data or conversation into an app-wide preference.
final _intentPages = Expando<_IntentMemory>();

class _IntentMemory {
  _IntentMemory(this.uid);
  // Native Run appends one card. Keep the same returned objects for Undo.
  final cards = <String, PackReadyAiHistoryCardStruct>{};
  PackReadyAiHistoryCardStruct card(_AiTurnRecord turn) =>
      cards[turn.id] = _historyCard(turn);
  final String uid;
  List<String> activities = [], templates = [];
  String pending = '';
  String question = '';
  List<String> options = [];
  void clearQuestion() {
    pending = question = '';
    options = [];
  }

  void load(List<_AiTurnRecord> turns) {
    clearQuestion();
    final recent = turns
            .where((t) => !t.undone && t.mutations.isNotEmpty)
            .firstOrNull
            ?.mutations ??
        const <_AiDocMutation>[];
    List<String> ids(String kind) => [
          for (final m in recent)
            if (m.collection == kind && m.kind != 'delete') m.docId
        ];
    activities = ids('packingLists');
    templates = ids('checklistTemplates');
  }
}

Set<String> _intentWords(String value) =>
    RegExp(r'[\p{L}\p{N}]+', unicode: true)
        .allMatches(value.toLowerCase())
        .map((m) => m[0]!)
        .toSet();

// One typo or adjacent transposition. Do not fuzzy-match short tokens or numbers.
bool _intentNear(String a, String b) {
  if (a == b) return true;
  if (a.length < 4 ||
      b.length < 4 ||
      (a.length - b.length).abs() > 1 ||
      RegExp(r'\d').hasMatch(a + b)) return false;
  if (a.length > b.length) return _intentNear(b, a);
  var i = 0;
  while (i < a.length && a[i] == b[i]) {
    i++;
  }
  if (a.length < b.length) return a.substring(i) == b.substring(i + 1);
  return a.substring(i + 1) == b.substring(i + 1) ||
      (i + 1 < a.length &&
          a[i] == b[i + 1] &&
          a[i + 1] == b[i] &&
          a.substring(i + 2) == b.substring(i + 2));
}

double _intentRank(String query, String text) {
  final words = _intentWords(query);
  final target = _intentWords(text);
  if (words.isEmpty || target.isEmpty) return 0;
  var matched = 0.0;
  for (final word in target) {
    if (words.contains(word)) {
      matched++;
    } else if (words.any((w) => _intentNear(word, w))) {
      matched += .82;
    } else if (words.any((w) => w.length >= 4 && word.startsWith(w))) {
      matched += .72;
    }
  }
  return matched == 0 ? 0 : .35 + .65 * matched / target.length;
}

String? _intentItem(String requested, List<PackItemStruct> items) {
  final exact = items.where(
      (i) => i.name.trim().toLowerCase() == requested.trim().toLowerCase());
  if (exact.isNotEmpty) return exact.length == 1 ? exact.first.name : null;
  final matches = items.where((i) =>
      _intentRank(requested, i.name) >= .87 &&
      _intentWords(requested).any((w) =>
          w.length >= 4 && _intentWords(i.name).any((t) => _intentNear(w, t))));
  if (matches.isNotEmpty)
    return matches.length == 1 ? matches.first.name : null;
  // Resolve a category alias only within a single already-bound inventory.
  for (final group in const [
    {'bottle', 'flask', 'canteen'},
    {'rucksack', 'backpack'},
    {'sneakers', 'trainers'},
    {'torch', 'flashlight'},
    {'sunscreen', 'sunblock'},
    {'swimsuit', 'swimwear'}
  ]) {
    if (!group.contains(requested.trim().toLowerCase())) continue;
    final candidates =
        items.where((i) => _intentWords(i.name).any(group.contains));
    if (candidates.length == 1) return candidates.first.name;
  }
  return null;
}

DateTime? _intentDate(String text, DateTime today) {
  final days = _calendarDays(text, today);
  return days.length == 1 ? days.single : null;
}

String? _intentClock(String text) {
  final times = _wallClocks(text);
  return times.length == 1 && times.single >= 0
      ? _wallTime(times.single)
      : null;
}

bool _intentRecurring(PackingListsRecord r) {
  final d = r.snapshotData;
  return r.recurring ||
      d['repeatSeriesId'] != null ||
      d['repeatRule'] is Map ||
      _linkedSeries(d);
}

bool _intentPlural(String s) => RegExp(
        r'\b(all|both|every|each|these|those|them|lists|activities|templates|routines|classes|appointments|events|sessions|occurrences)\b',
        caseSensitive: false)
    .hasMatch(s);

List<String> _intentCandidates(String text, _OrchSnapshot snapshot) {
  final query = text.toLowerCase();
  final repeat =
      RegExp(r'\b(recurring|repeating|repeats|weekly|daily|series|routine)\b')
          .hasMatch(query);
  final once = RegExp(
          r'\b(one[ -]?(time|off)|single(?! occurrence)|non[ -]?recurring)\b')
      .hasMatch(query);
  final focus = snapshot.focus;
  final selected = RegExp(
          r'\b(this (?:activity|event|one|list|trip)|current|selected|highlighted)\b')
      .hasMatch(query);
  final previous = RegExp(r'\b(it|that one|them|those|previous|last|same)\b')
      .hasMatch(query);
  final date = _intentDate(query, snapshot.today);
  final time = _intentClock(query);
  final moving =
      RegExp(r'\b(move|reschedule|shift|postpone)\b').hasMatch(query);
  final ranked = <String, double>{};
  for (final entry in snapshot.activitiesById.entries) {
    final id = entry.key;
    final r = entry.value;
    final recurring = _intentRecurring(r);
    if (once ? recurring : repeat && !recurring) continue;
    final data = r.snapshotData;
    final start = effectiveCalendarActivityDate(r);
    final title = _intentRank(query, r.tripName);
    final event =
        _intentRank(query, data['calendarEventTitle'] as String? ?? '');
    var score = title > event ? title : event;
    if (title > .8 &&
        _intentWords(r.tripName).length > 1 &&
        _intentWords(r.tripName).every((word) =>
            _intentWords(query).any((token) => _intentNear(word, token))))
      score += .15;
    final location = _intentRank(query, data['location'] as String? ?? '');
    if (r.activity.toLowerCase() != 'custom') {
      final kind = _intentRank(query, r.activity) * .6;
      if (kind > score) score = kind;
    }
    score += location * .45;
    if (selected && id == focus['selectedActivityId']) score += 1;
    if (score > 0 &&
        focus['selectedDate'] != null &&
        date == null &&
        start != null &&
        _ymd(start) == focus['selectedDate']) score += .12;
    if (previous &&
        (focus['recentActivityIds'] as List? ?? const []).contains(id))
      score += 1;
    if (score == 0 && repeat && id == focus['selectedActivityId']) score = .25;
    if (score == 0) continue;
    if (start != null) {
      if (date != null && _orchDay(start) == date) score += .5;
      if (!moving && time != null && DateFormat('HH:mm').format(start) == time)
        score += .5;
      if (RegExp(r'\b(morning|early|earlier)\b').hasMatch(query) &&
              start.hour < 12 ||
          query.contains('afternoon') && start.hour >= 12 && start.hour < 18 ||
          RegExp(r'\b(evening|late|later|night)\b').hasMatch(query) &&
              start.hour >= 18) score += .35;
    }
    ranked[id] = score;
  }
  if (ranked.isEmpty) return [];
  final best = ranked.values.reduce((a, b) => a > b ? a : b);
  return [
    for (final e in ranked.entries)
      if (best - e.value < .08) e.key
  ];
}

String? _intentTarget(String text, _OrchSnapshot snapshot) {
  final ids = _intentCandidates(text, snapshot);
  return ids.length == 1 ? ids.single : null;
}

List<String> _intentSkips(
    List<String> candidates, List<DateTime> days, _OrchSnapshot snapshot) {
  // Prefer the sole materialized family covering ALL specified dates, even
  // if a one-off with the same name sits on one of those days.
  if (candidates.length < 2 || days.length < 2) return candidates;
  final coverage = <String, Set<DateTime>>{};
  for (final id in candidates) {
    final record = snapshot.activitiesById[id]!;
    if (_linkedSeries(record.snapshotData)) return candidates;
    final key = record.snapshotData['repeatSeriesId'];
    final date = record.leaveDate?.toLocal();
    if (key is String && key.isNotEmpty && date != null) {
      (coverage[key] ??= <DateTime>{}).add(_orchDay(date));
    }
  }
  final full = coverage.keys.where((k) => coverage[k]!.containsAll(days));
  if (full.length != 1) return candidates;
  return [
    candidates.firstWhere((id) {
      final r = snapshot.activitiesById[id]!;
      return r.snapshotData['repeatSeriesId'] == full.single &&
          r.leaveDate != null &&
          _orchDay(r.leaveDate!.toLocal()) == days.first;
    })
  ];
}

void _intentFocus(_OrchSnapshot snapshot, Map<String, dynamic> page,
    String input, _IntentMemory? memory) {
  final now = DateTime.now();
  final focus = snapshot.focus;
  final records = snapshot.activitiesById;
  focus.addAll({
    'screen': 'PackReadyAi',
    ...page,
    'localTime': DateFormat('HH:mm').format(now),
    'zoneName': now.timeZoneName,
    'utcOffsetMinutes': now.timeZoneOffset.inMinutes,
    'tomorrow': _ymd(_dayAfter(snapshot.today)),
    'todayWeekday': snapshot.today.weekday,
    'recentActivityIds': (memory?.activities ?? const <String>[])
        .where(records.containsKey)
        .take(16)
        .toList(),
    'recentTemplateIds': (memory?.templates ?? const <String>[])
        .where(snapshot.templatesById.containsKey)
        .take(8)
        .toList(),
  });
  if (!records.containsKey(focus['selectedActivityId']))
    focus.remove('selectedActivityId');
  if (memory != null && memory.pending.isNotEmpty) {
    final answer = input.trim().toLowerCase();
    final n = switch (
        answer.replaceAll(RegExp(r'^(?:the |number |#)| one$|[.!?]$'), '')) {
      '1' || 'first' => 1,
      '2' || 'second' => 2,
      '3' || 'third' => 3,
      '4' || 'fourth' => 4,
      '5' || 'fifth' => 5,
      _ => 0
    };
    if (n > 0 &&
        n <= memory.options.length &&
        records.containsKey(memory.options[n - 1])) {
      focus['resolvedActivityId'] = memory.options[n - 1];
    }
    focus['previousRequest'] = memory.pending;
    focus['clarification'] = memory.question;
    focus['candidateIds'] = memory.options.where(records.containsKey).toList();
  }
}

Map<String, Object> _intentMetadata(PackingListsRecord doc, bool includeRule) {
  final d = doc.snapshotData;
  final rule = d['repeatRule'];
  final reminder = d['reminderTime'];
  return {
    for (final k in [
      'calendarEventId',
      'repeatSeriesId',
      'repeatOriginalDate',
      'calendarFrom',
      'calendarUntil',
      'calendarParentId',
      'originEventKey',
      'originCalendarSource'
    ])
      if (d[k] is String) k: d[k],
    if (d['calendarSkipFrom'] is Map)
      'calendarSkipFrom': {
        for (final e in (d['calendarSkipFrom'] as Map).entries)
          if (e.key is String && e.value is String) e.key: e.value,
      },
    if (includeRule && rule is Map)
      'repeatRule': {
        for (final k in [
          'startDate',
          'endDate',
          'startTime',
          'endTime',
          'weekdays',
          'excludeHolidays',
          'dayExceptions',
          'excludedDates'
        ])
          if (rule[k] != null) k: rule[k],
      },
    if (d['reminderLeadMinutes'] is int)
      'reminderLeadMinutes': d['reminderLeadMinutes'],
    if (reminder is DateTime)
      'reminderTime': reminder.toLocal().toIso8601String(),
    if (reminder is Timestamp)
      'reminderTime': reminder.toDate().toLocal().toIso8601String(),
    if (d['completed'] == true) 'completed': true,
  };
}

// A single request clause owns the scope. Never use an exception as the
// selected date, a range boundary, a target name or a clock.
class _RequestScope {
  _RequestScope(String input, DateTime today) {
    final raw = input.trim().toLowerCase();
    final negative = RegExp(
        r"\b(?:except(?: for)?|excluding|apart from|other than|but not|keep|preserve|leave alone|do not|don['’]t|never|not)\b");
    final parts =
        RegExp(r'\b(?:skip|omit|remove|delete|erase|ditch|cancel|move|shift|change|add|adjust|stop|take|drop|replace|put|notify|remind)\b')
                .hasMatch(raw)
            ? negative.allMatches(raw).toList()
            : <RegExpMatch>[];
    text = parts.isEmpty ? raw : raw.substring(0, parts.first.start).trim();
    for (final (i, m) in parts.indexed) {
      final tail = raw.substring(
          m.end, i + 1 < parts.length ? parts[i + 1].start : raw.length);
      final dates = _calendarDays(tail, today);
      protectedClocks.addAll(_wallClocks(tail));
      if (dates.isEmpty &&
          protectedClocks.isEmpty &&
          !RegExp(r'\b(?:other|remaining)\b').hasMatch(tail)) {
        throw const FormatException(
            'Which activities or dates should stay unchanged?');
      }
      protected.addAll(dates.map(_ymd));
    }
    if (text.isEmpty)
      throw const FormatException('What should change? Nothing was applied.');
    days = _calendarDays(text, today);
    whole = _wholeFamily(text);
    future = RegExp(
            r'\b(?:future|going forward|from now|starting|from .+? (?:onward|forward)|from .+? on(?:\s+(?:move|add|remove|skip|change)|[.!?]?$)|upcoming)\b')
        .hasMatch(text);
    dayWide =
        RegExp(r'\b(?:both|all times|all sessions|whole day|entire day)\b')
            .hasMatch(text);
    final span = RegExp(
            r'\b(this|next|last)\s+(?:(?:whole|entire)\s+)?(week|month|year)\b')
        .firstMatch(text);
    if (span != null) {
      final shift = span[1] == 'next'
          ? 1
          : span[1] == 'last'
              ? -1
              : 0;
      if (span[2] == 'week') {
        from = _dayAfter(today, 1 - today.weekday + 7 * shift);
        until = _dayAfter(from!, 7);
      } else if (span[2] == 'month') {
        from = DateTime(today.year, today.month + shift);
        until = DateTime(today.year, today.month + shift + 1);
      } else {
        from = DateTime(today.year + shift);
        until = DateTime(today.year + shift + 1);
      }
    }
    final month = RegExp(
            r'\b(?:in|during|for)\s+(jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)[a-z]*\b(?:\s+(\d{4}))?(?!\s+\d)')
        .firstMatch(text);
    if (month != null &&
        !RegExp(r'\b(?:jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)[a-z]*\s+\d{1,2}\b')
            .hasMatch(text)) {
      final n = 'jan feb mar apr may jun jul aug sep oct nov dec'
              .split(' ')
              .indexOf(month[1]!) +
          1;
      final y = int.tryParse(month[2] ?? '') ??
          today.year + (n < today.month ? 1 : 0);
      from = DateTime(y, n);
      until = DateTime(y, n + 1);
    }
    if (days.length == 2 &&
        RegExp(r'\b(?:through|until|between|to)\b').hasMatch(text) &&
        !RegExp(r'\b(?:move|reschedule|shift|postpone)\b').hasMatch(text)) {
      from = days.first;
      until = RegExp(r'\buntil\b').hasMatch(text)
          ? days.last
          : _dayAfter(days.last);
    }
    if (future) from ??= days.firstOrNull ?? DateTime.now();
    if (days.any((d) => protected.contains(_ymd(d))) &&
        until == null &&
        !future) {
      throw const FormatException(
          'The same date is selected and protected. Which date should change?');
    }
  }
  late final String text;
  late final List<DateTime> days;
  late final bool whole, future, dayWide;
  DateTime? from, until;
  final protected = <String>{};
  final protectedClocks = <int>{};
  bool get bounded => until != null || protected.isNotEmpty;
  bool allows(DateTime day) =>
      !protected.contains(_ymd(day)) &&
      !protectedClocks.contains(day.hour * 60 + day.minute) &&
      (from == null || !day.isBefore(from!)) &&
      (until == null || day.isBefore(until!));
}

bool _wholeFamily(String text) =>
    !RegExp(r'\b(?:whole|entire)\s+(?:week|month|year|day|time|checklist|list)\b')
        .hasMatch(text) &&
    RegExp(r'\b(?:(?:entire|whole)\s+(?:[\w/-]+ ){0,5}(?:series|routine|schedule|activity|sessions|occurrences|dates)|all (?:of )?(?:(?:my|the) )?(?:[\w/-]+ ){0,4}(?:series|occurrences|sessions|dates|activities|lists)|every (?:occurrence|session|date))\b')
        .hasMatch(text);

String? _itemRequest(
    String text, _OrchSnapshot snapshot, List<Map<String, dynamic>> steps) {
  final item = RegExp(
          r'^(?:please )?(remove|delete|drop|take|add|include|put)\s+(?:the |a |an |my )?(.+?)\s+(from|off|to|on|in)\s+(?:the |my )?(.+?)[.!?]*$')
      .firstMatch(text);
  if (item == null) return null;
  final removing = const {'remove', 'delete', 'drop', 'take'}.contains(item[1]);
  if (removing && item[3] != 'from' && item[3] != 'off') return null;
  if (!removing && !const {'to', 'on', 'in'}.contains(item[3])) return null;
  final name = item[2]!.trim();
  if (RegExp(
          r'\b(?:series|occurrences?|sessions?|activity|activities|lists?|calendar|reminders?)\b')
      .hasMatch(name)) return null;
  final id = _intentTarget(item[4]!, snapshot);
  final record = snapshot.activitiesById[id];
  final destructive = steps.any((s) =>
      s['type'] == 'delete_activities' || s['type'] == 'delete_templates');
  if (record == null)
    return destructive
        ? 'Which list contains the item you want to remove?'
        : null;
  if (steps.length == 1 && steps.single['type'] == 'edit_activity_items') {
    steps.single['activityId'] = id;
    return null;
  }
  if (steps.isNotEmpty && !destructive) return null;
  if (steps.length > 1 ||
      RegExp(r'\b(?:and|or|except|then)\b|[,;:]').hasMatch(name))
    return 'Which individual items should change?';
  final canonical = removing ? _intentItem(name, record.items) : name;
  if (canonical == null)
    return 'Which item should I remove from ' + record.tripName + '?';
  steps
    ..clear()
    ..add({
      'type': 'edit_activity_items',
      'activityId': id,
      'addItems': [if (!removing) canonical],
      'removeItems': [if (removing) canonical]
    });
  return null;
}

List<String> _requestClauses(String prompt) => prompt
    .toLowerCase()
    .split(RegExp(
        r'(?:[;,\n.!?]+|\b(?:and(?: then)?|then|also|plus|after that)\b)\s*(?=(?:please\s+)?(?:add|put|delete|remove|create|make|skip|omit|move|reschedule|remind|notify|alert|set|adjust|change|cancel|clear|turn off|disable|pack|include|shift|postpone|stop)\b)'))
    .map((s) => s.trim())
    .where((s) => s.isNotEmpty)
    .toList();

bool _reminderClause(String clause) => RegExp(
        r'^(?:please\s+)?(?:(?:remind|notify|alert)\b|(?:set|add|move|adjust|change|clear|turn off|disable|remove|cancel|delete)\b.*\b(?:reminders?|alerts?)\b)')
    .hasMatch(clause);

String? _bindOne(String clause, _OrchSnapshot snapshot,
    List<Map<String, dynamic>> steps, _IntentMemory? memory, String? prior) {
  final original = clause.toLowerCase().trim();
  final moving = RegExp(r'\b(?:move|shift|postpone|reschedule|push back)\b')
      .hasMatch(original);
  final removing = RegExp(
          r'\b(?:delete|erase|remove|ditch|cancel|drop|skip|omit|miss|stop|get rid of|take)\b')
      .hasMatch(original);
  final hasDelete = steps.any((a) =>
      a['type'] == 'delete_activities' || a['type'] == 'delete_templates');
  if (hasDelete && !removing && !moving)
    return 'Which change did you want to make? No list was removed.';
  if (steps.isNotEmpty &&
      steps.every((a) => a['type'].toString().startsWith('draft_'))) {
    if (removing &&
        !moving &&
        !RegExp(r'\b(?:schedule|create|draft|build|plan|pack)\b')
            .hasMatch(original))
      return 'Should I create a new list or change an existing one?';
    for (final a in steps) {
      a['_clause'] = original;
    }
    return null;
  }
  final scope = _RequestScope(original, snapshot.today);
  final s = scope.text;
  if ((removing || moving) &&
      !RegExp(r'\b(?:delete|erase|remove|ditch|cancel|drop|skip|omit|miss|stop|get rid of|take|move|shift|postpone|reschedule|push back)\b')
          .hasMatch(s)) return 'Which change should I make?';
  final records = snapshot.activitiesById;
  final deictic = RegExp(r'\b(?:it|that one|the same activity)\b').hasMatch(s);
  final independent = prior != null && deictic ? prior : null;
  final named = _intentCandidates(s, snapshot);
  final selected = snapshot.focus['resolvedActivityId'] ??
      (RegExp(r'\b(?:this (?:occurrence|activity|list|event)|selected|current)\b')
              .hasMatch(s)
          ? snapshot.focus['selectedActivityId']
          : null);
  final target = independent ??
      (selected is String && records.containsKey(selected)
          ? selected
          : named.length == 1
              ? named.single
              : null);
  if (!moving &&
      !s.contains('reminder') &&
      !s.contains('template') &&
      (steps.isEmpty ||
          hasDelete ||
          steps.length == 1 && steps.single['type'] == 'edit_activity_items')) {
    final issue = _itemRequest(s, snapshot, steps);
    if (issue != null) return issue;
  }
  final action = steps.firstOrNull;
  final deletion = action?['type'] == 'delete_activities';
  final ids = action?['activityIds'];
  if (deletion && !moving) {
    if (!removing ||
        RegExp(r'\b(?:items?|gear|contents|from (?:my|the) .*(?:list|checklist))\b')
                .hasMatch(s) &&
            !RegExp(r'\b(?:whole|entire)\b').hasMatch(s))
      return 'Do you want to remove an item or the list?';
    if (target == null &&
        named.isEmpty &&
        !RegExp(r'\b(?:all|every)\s+(?:of my |my )?(?:activities|lists)\b')
            .hasMatch(s)) return 'Which activity should I remove?';
    if (target != null &&
        ids is List &&
        ids.length == 1 &&
        ids.single != target &&
        !scope.whole &&
        !scope.future &&
        !scope.bounded) {
      action!['activityIds'] = [target];
    }
  }
  if (action != null &&
      target != null &&
      const {
        'edit_activity_items',
        'reschedule_activity',
        'exclude_calendar_dates',
        'set_reminder'
      }.contains(action['type']) &&
      steps.length == 1 &&
      !scope.whole &&
      !scope.future &&
      !scope.bounded &&
      (independent != null ||
          selected == target ||
          named.length == 1 &&
              _intentRank(s, records[target]!.tripName) >= .87)) {
    action['activityId'] = target;
  }
  if (deletion &&
      ids is List &&
      ids.isNotEmpty &&
      (scope.until != null ||
          scope.future ||
          scope.bounded && scope.whole ||
          scope.days.length > 1 && ids.length > 1 ||
          scope.dayWide && ids.length > 1)) {
    // An explicitly enumerated range is not a series handle. Verify all of it
    // against the actual records and never grow the set from one of its IDs.
    final groups = {
      for (final k in named) records[k]?.snapshotData['repeatSeriesId']
    }..remove(null);
    final allowed = records.entries.where((e) =>
        named.contains(e.key) ||
        groups.contains(e.value.snapshotData['repeatSeriesId']));
    if (!ids.every((id) => allowed.any((e) => e.key == id)))
      return 'Which records belong in this range?';
    if (ids.every((id) => !_linkedSeries(records[id]!.snapshotData))) {
      final times = _wallClocks(s);
      final dates = scope.days.map(_ymd).toSet();
      final covered = <String>{};
      for (final id in ids) {
        final day = records[id]!.leaveDate?.toLocal();
        if (day == null ||
            !scope.allows(day) ||
            times.isNotEmpty && !times.contains(day.hour * 60 + day.minute) ||
            scope.until == null &&
                !scope.future &&
                dates.isNotEmpty &&
                !dates.contains(_ymd(day))) {
          return 'Which activity and time should I remove within the requested dates?';
        }
        if (!covered.add(_ymd(day)) &&
            !scope.dayWide &&
            !scope.whole &&
            !scope.future &&
            scope.until == null) return 'Which time should I remove?';
      }
      if (scope.until == null && !scope.future && !covered.containsAll(dates))
        return 'Which dates should be included?';
      action!['_verifiedIds'] = true;
    }
  } else if (selected != null &&
      target == selected &&
      steps.isNotEmpty &&
      records.containsKey(selected)) {
    if (deletion) action!['activityIds'] = [selected];
    if (action?['activityId'] != null) action!['activityId'] = selected;
  } else {
    final problem = _groundIntent(s, snapshot, steps, memory);
    if (problem != null) return problem;
  }
  if (moving &&
      steps.isEmpty &&
      independent != null &&
      _intentClock(s) != null) {
    steps.add({
      'type': 'reschedule_activity',
      'activityId': independent,
      'startTime': _intentClock(s)
    });
  }
  for (final step in steps) {
    step['_clause'] = s;
    step['_scope'] = scope;
    if (target != null && target == selected) step['_selection'] = target;
  }
  return null;
}

String? _bindRequests(String prompt, _OrchSnapshot snapshot,
    List<Map<String, dynamic>> steps, _IntentMemory? memory) {
  final clauses = _requestClauses(prompt);
  final protect =
      RegExp(r"^(?:please )?(?:do not|don['’]t|never|keep|preserve)\b");
  // A vetoed second command cannot be consumed as another positive action.
  final veto = RegExp(
          r"[.!?;]\s*(?:please )?(?:do not|don['’]t|never)\s+(?:delete|erase|remove|cancel)\s+(.+)$")
      .firstMatch(prompt.toLowerCase());
  if (veto != null && clauses.length == 1) {
    final blocked = _intentTarget(veto[1]!, snapshot);
    if (blocked == null) return 'Which list must be kept?';
    steps.removeWhere((a) =>
        a['type'] == 'delete_activities' &&
        a['activityIds'] is List &&
        (a['activityIds'] as List).length == 1 &&
        (a['activityIds'] as List).single == blocked);
    if (steps.any((a) => a['type'] == 'delete_activities'))
      return 'Which lists must be kept?';
    clauses[0] = prompt.substring(0, veto.start).trim().toLowerCase();
  }
  if (clauses.length > 1 && protect.hasMatch(clauses.first)) {
    final first = clauses.removeAt(0);
    clauses[0] = clauses[0] + ' ' + first;
  } else if (clauses.length == 1 && protect.hasMatch(clauses.first)) {
    final forward = clauses.first
        .split(RegExp(r'\s+but\s+(?=(?:delete|skip|remove|move|omit)\b)'));
    if (forward.length == 2) clauses[0] = forward.last + ' ' + forward.first;
  }
  for (final step in steps) {
    step.removeWhere((key, _) => key.startsWith('_'));
  }
  const incomplete =
      'Which changes go with each activity? Nothing was applied.';
  if (clauses.length < 2)
    return _bindOne(
        clauses.firstOrNull ?? prompt, snapshot, steps, memory, null);
  final rest = steps.toList();
  final result = <Map<String, dynamic>>[];
  String? prior;
  for (final clause in clauses) {
    final reminder = _reminderClause(clause);
    final moving = RegExp(r'^(?:please )?(?:move|shift|postpone|reschedule)\b')
        .hasMatch(clause);
    final skip =
        RegExp(r'^(?:please )?(?:skip|omit|miss|stop)\b').hasMatch(clause);
    final delete =
        RegExp(r'\b(?:delete|erase|ditch|remove|cancel|get rid of)\b')
            .hasMatch(clause);
    bool accepts(Map<String, dynamic> a) {
      final op = a['type'];
      if (reminder) return op == 'set_reminder';
      if (moving) return op == 'reschedule_activity';
      if (skip) return op == 'exclude_calendar_dates';
      if (delete)
        return op == 'delete_activities' ||
            op == 'delete_templates' ||
            op == 'exclude_calendar_dates' ||
            op == 'edit_activity_items' ||
            op == 'edit_template_items';
      return op == 'edit_activity_items' ||
          op == 'edit_template_items' ||
          op == 'draft_activity' ||
          op == 'draft_calendar_events' ||
          op == 'draft_template';
    }

    final matches = rest.where(accepts).toList();
    final target = _intentTarget(clause, snapshot);
    final step = matches
            .where((a) =>
                target != null &&
                (a['activityId'] == target ||
                    (a['activityIds'] is List &&
                        (a['activityIds'] as List).contains(target))))
            .firstOrNull ??
        matches.firstOrNull;
    if (step != null) rest.remove(step);
    final part = <Map<String, dynamic>>[if (step != null) step];
    if (reminder) {
      final implicit =
          !RegExp(r'\b(?:for|about|on|of)\s+(?!(?:it|that|this|the same|me)\b)')
              .hasMatch(clause);
      final choices = _intentCandidates(
          clause.replaceAll(RegExp(r'\b(?:earlier|later)\b'), ''), snapshot);
      final id = implicit &&
              prior != null &&
              (choices.isEmpty || choices.contains(prior))
          ? prior
          : choices.singleOrNull;
      if (id == null || step != null && step['activityId'] != id)
        return 'Which activity should this reminder apply to? Nothing was applied.';
      result.add({
        ...?step,
        'type': 'set_reminder',
        'activityId': id,
        '_clause': clause,
        '_scope': _RequestScope(clause, snapshot.today)
      });
      prior = id;
      continue;
    }
    final problem = _bindOne(clause, snapshot, part, memory, prior);
    if (problem != null) return problem;
    if (part.isEmpty) return incomplete;
    final op = part.first['type'];
    if (skip && op != 'exclude_calendar_dates' ||
        moving && op != 'reschedule_activity') return incomplete;
    result.addAll(part);
    prior = part.last['activityId'] as String?;
  }
  // Preserve successive deltas for a single list, and multiple explicit skips.
  for (final extra in rest) {
    final kind = extra['type'];
    if (!const {
      'edit_activity_items',
      'edit_template_items',
      'exclude_calendar_dates'
    }.contains(kind)) return incomplete;
    final id = kind == 'edit_template_items' ? 'templateId' : 'activityId';
    final bound =
        result.where((a) => a['type'] == kind && a[id] == extra[id]).lastOrNull;
    if (bound == null) return incomplete;
    result.add(
        {...extra, '_scope': bound['_scope'], '_clause': bound['_clause']});
  }
  steps
    ..clear()
    ..addAll(result);
  return null;
}

String? _groundIntent(String prompt, _OrchSnapshot snapshot,
    List<Map<String, dynamic>> actions, _IntentMemory? memory) {
  final s = prompt.toLowerCase();
  bool has(String pattern) => RegExp(pattern).hasMatch(s);
  final delete = has(r'\b(delete|erase|remove|ditch|cancel|get rid of)\b');
  final skip = has(r'\b(skip|omit|miss)\b|\btake\b.*\boff (?:from|for)\b');
  final move = has(r'\b(move|shift|reschedule|postpone)\b');
  final remind = has(r'\b(remind|reminders?|notify|alert)\b');
  final whole = _wholeFamily(s);
  final repeat =
      has(r'\b(recurring|repeating|weekly|daily|series|routine)\b') &&
          !has(r'\b(non[ -]?recurring|one[ -]?time)\b');
  final plural = _intentPlural(s);
  final negative = has(r'\b(not|never|avoid|instead)\b|n[’\x27]t\b');
  final template = has(r'\btemplates?\b');
  final action = actions.firstOrNull;
  final op = action?['type'];
  final removing = op == 'delete_activities' || op == 'delete_templates';
  final empty = actions.isEmpty;
  final ids = action?['activityIds'];
  final dayList = _calendarDays(s, snapshot.today);
  final clock = _intentClock(s);
  final direct = !negative &&
      !has(
          r'\b(can i|how|why|should i|what if|did|could i|will it|was|whether|if)\b') &&
      !has(
          r'\b(except|unless|without|but|keep|leave|items?|gear|provider|link|packed|from my|off my)\b') &&
      !has(r'\b(on|in|at|off)\s+(my|the)\s+.*\b(list|checklist|template)\b');
  if (delete && has(r'\bkeep\b.*\b(unchanged|intact|as is)\b') ||
      removing && negative) {
    return 'Should I keep the record or delete it?';
  }
  if (actions.length > 1) return null;
  if (removing && remind)
    return 'Should I remove just the reminder or the activity too?';
  if (template &&
      delete &&
      direct &&
      !plural &&
      (empty || op == 'delete_templates')) {
    final matches = _rankedTemplates(prompt, snapshot);
    if (matches.length > 1 ||
        matches.isEmpty && (action?['templateIds'] as List?)?.length != 1) {
      return 'Which template should I delete? ${matches.take(4).map((t) => t.name).join(' / ')}';
    }
    if (matches.length == 1) {
      actions
        ..clear()
        ..add({
          'type': 'delete_templates',
          'templateIds': [matches.single.reference.id]
        });
    }
    return null;
  }
  if (template ||
      plural && !(skip && has(r'\bevery\b')) ||
      !empty &&
          !const {
            'delete_activities',
            'edit_activity_items',
            'exclude_calendar_dates',
            'reschedule_activity',
            'set_reminder'
          }.contains(op)) return null;
  final ranked = _intentCandidates(prompt, snapshot);
  final candidates = skip ? _intentSkips(ranked, dayList, snapshot) : ranked;
  final records = snapshot.activitiesById;
  // Unkeyed legacy lists have no reliable parent. Honor a complete supplied
  // set only, and present each identified row separately for confirmation.
  if (op == 'delete_activities' &&
      whole &&
      dayList.isEmpty &&
      ids is List &&
      ids.length > 1 &&
      ids.length == candidates.length &&
      ids.toSet().containsAll(candidates) &&
      candidates.every((k) {
        final r = records[k]!;
        return r.recurring &&
            r.snapshotData['calendarSource'] == packReadyCalendarSource &&
            r.snapshotData['repeatSeriesId'] == null &&
            !_linkedSeries(r.snapshotData);
      })) return null;
  final resolved = snapshot.focus['resolvedActivityId'];
  final explicit = snapshot.focus['selectedActivityId'];
  final deictic =
      has(r'\b(this|current|selected|highlighted)\s+(?:whole |recurring )?(?:activity|list|trip|event|one)\b') ||
          has(r'\b(move|delete|remove|reschedule) this\b');
  String? id = resolved is String && records.containsKey(resolved)
      ? resolved
      : deictic && explicit is String && records.containsKey(explicit)
          ? explicit
          : candidates.length == 1
              ? candidates.single
              : null;
  if (id != null && repeat && !_intentRecurring(records[id]!)) id = null;
  // Family expansion is exclusively the calendar owner's job. One member
  // is sufficient to name a verified family, never a title-only group.
  if (id == null &&
      candidates.length > 1 &&
      !((delete || skip) && dayList.length == 1 && !whole) &&
      (whole || repeat || skip || move)) {
    final families = {
      for (final k in candidates) records[k]!.snapshotData['repeatSeriesId']
    };
    if (families.length == 1 &&
        families.single is String &&
        families.single != '') id = candidates.first;
  }
  if (id == null &&
      op == 'exclude_calendar_dates' &&
      dayList.length > 1 &&
      candidates.contains(action?['activityId'])) {
    final anchor = records[action?['activityId']]!;
    // Calendar validates each named day and requires exactly one matching
    // legacy row per day before staging anything.
    if (anchor.recurring &&
        anchor.snapshotData['repeatSeriesId'] == null &&
        anchor.snapshotData['calendarSource'] == packReadyCalendarSource &&
        anchor.leaveDate != null &&
        dayList.contains(_orchDay(anchor.leaveDate!.toLocal()))) {
      id = anchor.reference.id;
    }
  }
  if (id == null &&
      candidates.length > 1 &&
      (delete || skip || move || remind || op == 'edit_activity_items')) {
    if (memory != null) memory.options = candidates.take(5).toList();
    return 'Which activity? ' +
        [
          for (final (i, v) in candidates.take(5).indexed)
            '${i + 1}. ${records[v]!.tripName} · ${_activityScope(records[v]!)}'
        ].join(' / ');
  }
  if (id == null) {
    if ((ids is List && ids.length > 1) || repeat && removing)
      return 'Which recurring activity did you mean?';
    return null;
  }
  if (empty &&
      !negative &&
      !has(
          r'\b(can i|how|why|should i|what if|did|could i|will it|was|whether|if)\b')) {
    final add = RegExp(
            r'^(?:please )?(?:add|put|include)\s+(?:an? )?(.+?)\s+(?:to|on|in)\s+(?:it|that|this)(?: (?:activity|list|too))?[.!]?$',
            caseSensitive: false)
        .firstMatch(prompt.trim());
    if (add != null && !has(r'\b(and|or|then|except)\b|,')) {
      actions.add({
        'type': 'edit_activity_items',
        'activityId': id,
        'addItems': [add[1]!.trim()],
        'removeItems': <String>[]
      });
    } else if (remind && !move && !skip) {
      actions.add({'type': 'set_reminder', 'activityId': id});
    } else if (move &&
        !delete &&
        !remind &&
        (clock != null || dayList.isNotEmpty) &&
        !has(r'\b(by|earlier|later|before|after|until)\b')) {
      final future = has(r'\b(from|starting|future|going forward)\b');
      actions.add({
        'type': 'reschedule_activity',
        'activityId': id,
        if (!future && dayList.isNotEmpty) 'date': _ymd(dayList.last),
        if (dayList.length == 2) 'dates': [_ymd(dayList.first)],
        if (clock != null) 'startTime': clock,
        if (future) 'scope': 'future',
        if (future && dayList.isNotEmpty) 'effectiveFrom': _ymd(dayList.first)
      });
    } else if (skip &&
        (dayList.isNotEmpty || has(r'\bevery\s+\w+day\b')) &&
        !has(r'\b(except|unless|instead)\b')) {
      actions.add({
        'type': 'exclude_calendar_dates',
        'activityId': id,
        'dates': dayList.map(_ymd).toList()
      });
    } else if (delete &&
        direct &&
        !has(r'\b(remove|ditch|delete)\b.+\s(off|from|on|in)\s') &&
        !has(r'\b(and|through|until|from|calendar event|only the item)\b') &&
        (dayList.isNotEmpty ||
            !has(
                r'\b(occurrence|instance|next|today|tomorrow|yesterday|week|month|date|before|after)\b|\d'))) {
      actions.add(dayList.isNotEmpty
          ? {
              'type': 'exclude_calendar_dates',
              'activityId': id,
              'dates': dayList.map(_ymd).toList()
            }
          : {
              'type': 'delete_activities',
              'activityIds': [id]
            });
    }
  } else if (op == 'delete_activities') {
    if ((delete || skip) &&
        dayList.isNotEmpty &&
        !whole &&
        !has(r'\b(from|until|through|every)\b')) {
      actions
        ..clear()
        ..add({
          'type': 'exclude_calendar_dates',
          'activityId': id,
          'dates': dayList.map(_ymd).toList()
        });
    } else if (repeat ||
        ids is List && ids.length > 1 ||
        deictic ||
        resolved == id) {
      action!['activityIds'] = [id];
    }
  } else if (action != null &&
      (resolved == id || deictic || repeat || has(r'\b(it|that one)\b'))) {
    action['activityId'] = id;
  }
  return null;
}

List<ChecklistTemplatesRecord> _rankedTemplates(
    String query, _OrchSnapshot snapshot) {
  final ranks = {
    for (final t in snapshot.templatesById.values) t: _intentRank(query, t.name)
  };
  final best = ranks.values.fold<double>(0, (a, b) => a > b ? a : b);
  return [
    for (final e in ranks.entries)
      if (e.value >= .60 && best - e.value < .08) e.key
  ];
}

class _OrchSnapshot {
  final focus = <String, dynamic>{};
  _OrchSnapshot({
    required this.today,
    required this.originals,
    required this.calendars,
    required this.calendarSeries,
    required this.calendarEvents,
    required this.rawEvents,
    required this.activitiesById,
    required this.templatesById,
    required this.draftSources,
  });

  final DateTime today;
  final Map<String, String?> originals;
  final List<Map<String, dynamic>> calendars;
  final List<Map<String, dynamic>> calendarSeries;
  final List<Map<String, dynamic>> calendarEvents;
  final List<PackReadyCalendarEventStruct> rawEvents;
  final Map<String, PackingListsRecord> activitiesById;
  final Map<String, ChecklistTemplatesRecord> templatesById;
  final List<Map<String, Object>> draftSources;

  Map<String, dynamic> toPayload(String prompt) {
    final activities = <Map<String, dynamic>>[];

    final targets = _intentCandidates(prompt, this).toSet();
    final selected = focus['selectedActivityId'];
    final latest = focus['recentActivityIds'] as List? ?? const [];
    final dates = _calendarDays(prompt.toLowerCase(), today).map(_ymd).toSet();
    final pinned = {selected, focus['resolvedActivityId'], ...latest};
    final rankedTemplates = _rankedTemplates(prompt, this);
    final selectedSeries = <String>{};
    final rankedEvents = [...calendarEvents];
    int relevance(Map<String, dynamic> e) =>
        (_intentRank(prompt, e['title'] as String) * 10).round() +
        (dates.contains(e['date']) ? 6 : 0) +
        (focus['selectedDate'] != null && e['date'] == focus['selectedDate']
            ? 2
            : 0);
    if (rankedEvents.length > 120) {
      final scores = {for (final e in rankedEvents) e: relevance(e)};
      rankedEvents.sort((a, b) => scores[b]!.compareTo(scores[a]!));
    }
    final payload = <String, dynamic>{
      'prompt': prompt,
      'today': _ymd(today),
      // Existing callables forward only five arrays. Keep this id-less
      // metadata envelope separate from real calendar records.
      'calendars': [
        ...calendars,
        {
          'workspaceContext': {
            ...focus,
            'mentionedDates': dates.toList(),
            'candidateActivityIds': targets.take(12).toList(),
            'candidateTemplateIds': [
              for (final t in rankedTemplates.take(6)) t.reference.id
            ],
          }
        }
      ],
      'calendarSeries': calendarSeries,
      'calendarEvents': rankedEvents.take(120).toList(),
      'activities': activities,
      'templates': [
        for (final tpl
            in {...rankedTemplates, ...templatesById.values}.take(40))
          {
            'id': tpl.reference.id,
            'name': _orchClip(tpl.name, 80),
            'activity': _orchClip(tpl.activity, 40),
            'items': [
              for (final item in tpl.items.take(16))
                if (item.name.trim().isNotEmpty) _orchClip(item.name, 60),
            ],
          },
      ],
    };
    final ordered = [
      for (final doc in activitiesById.values)
        (
          doc: doc,
          start: effectiveCalendarActivityDate(doc),
          priority: targets.contains(doc.reference.id)
              ? 0
              : pinned.contains(doc.reference.id)
                  ? 1
                  : 2
        ),
    ];
    int distance(DateTime? start) => start == null
        ? 1 << 31
        : today.difference(_orchDay(start)).abs().inHours;
    ordered.sort((a, b) => a.priority == b.priority
        ? distance(a.start).compareTo(distance(b.start))
        : a.priority.compareTo(b.priority));
    // Use the callable's snapshot size limit instead of cutting off arbitrary IDs.
    var remaining = 250000 - utf8.encode(jsonEncode(payload)).length;
    for (final (doc: doc, start: start, priority: _) in ordered) {
      final activity = <String, dynamic>{
        'id': doc.reference.id,
        'tripName': _orchClip(doc.tripName, 80),
        'activity': _orchClip(doc.activity, 40),
        ..._activityTiming(doc, start),
        'recurring': _intentRecurring(doc),
        ..._intentMetadata(
            doc,
            doc.snapshotData['repeatSeriesId'] is! String ||
                selectedSeries
                    .add(doc.snapshotData['repeatSeriesId'] as String)),
        if (activities.length < 12 &&
            (targets.contains(doc.reference.id) ||
                pinned.contains(doc.reference.id)))
          'itemDetails': [
            for (final (i, item) in doc.items.take(40).indexed)
              {
                'index': i,
                'name': _orchClip(item.name, 72),
                'packed': item.packed,
                if (item.detail.isNotEmpty) 'detail': _orchClip(item.detail, 80)
              }
          ],
        if (doc.snapshotData['location'] is String &&
            (doc.snapshotData['location'] as String).trim().isNotEmpty)
          'location': _orchClip(doc.snapshotData['location'] as String, 80),
        if (doc.snapshotData['calendarSource'] is String)
          'calendarSource': doc.snapshotData['calendarSource'],
        if (doc.snapshotData['calendarId'] is String)
          'calendarId': doc.snapshotData['calendarId'],
        if (doc.snapshotData['calendarEventKey'] is String)
          'calendarEventKey': doc.snapshotData['calendarEventKey'],
        if (doc.snapshotData['calendarEventTitle'] is String)
          'calendarEventTitle': _orchClip(
            doc.snapshotData['calendarEventTitle'] as String,
            80,
          ),
        if (doc.snapshotData['calendarWeekdays'] is List &&
            (doc.snapshotData['calendarWeekdays'] as List).isNotEmpty)
          'calendarWeekdays': doc.snapshotData['calendarWeekdays'],
        if (doc.snapshotData['calendarExcludedDates'] is List &&
            (doc.snapshotData['calendarExcludedDates'] as List).isNotEmpty)
          'calendarExcludedDates': doc.snapshotData['calendarExcludedDates'],
        'items': [
          for (final item in doc.items.take(16))
            if (item.name.trim().isNotEmpty) _orchClip(item.name, 60),
        ],
      };
      final bytes = utf8.encode(jsonEncode(activity)).length + 1;
      if (bytes > remaining) continue;
      remaining -= bytes;
      activities.add(activity);
    }
    return payload;
  }
}

Map<String, Object> _activityTiming(
  PackingListsRecord record,
  DateTime? start,
) {
  if (start == null) return {};
  final end = calendarActivityEnd(record);
  final allDay = record.snapshotData['calendarAllDay'] == true ||
      (end == null && start == _orchDay(start));
  return {
    'leaveDate': _ymd(start),
    'allDay': allDay,
    if (!allDay) 'startTime': DateFormat('HH:mm').format(start),
    if (end != null) ...{
      'endDate': _ymd(allDay ? _dayAfter(end, -1) : end),
      if (!allDay) 'endTime': DateFormat('HH:mm').format(end),
    },
  };
}

Future<_OrchSnapshot> _collectOrchestratorSnapshot(
  DocumentReference user,
) async {
  final today = _orchDay(DateTime.now());
  final sync = CalendarSync(user);
  final results = await Future.wait([
    sync.restore(migrate: false).then((_) => sync.savedEvents()),
    _readActivities(user),
    ChecklistTemplatesRecord.collection(user)
        .limit(40)
        .get(const GetOptions(source: Source.server)),
  ]).timeout(const Duration(seconds: 12));

  final savedCalendar = results[0] as ({
    List<PackReadyCalendarEventStruct> events,
    String? warning,
    String? notice,
  });
  final activityDocs = (results[1] as QuerySnapshot).docs;
  final templateDocs = (results[2] as QuerySnapshot).docs;

  final windowStart = today.subtract(const Duration(days: 14));
  final windowEnd = today.add(const Duration(days: 365));
  final demoEnd = today.add(const Duration(days: 120));

  final rawEvents = <PackReadyCalendarEventStruct>[
    ...savedCalendar.events.where((ev) {
      final start = _orchEventStart(ev);
      return start != null &&
          !start.isBefore(windowStart) &&
          !start.isAfter(windowEnd);
    }),
  ];
  if (sync.example.enabled) {
    final seenDemo = <String>{};
    for (var d = windowStart;
        !d.isAfter(demoEnd);
        d = DateTime(d.year, d.month, d.day + 1)) {
      for (final ev in packReadyDemoCalendar(d)) {
        if (seenDemo.add(ev.id)) rawEvents.add(ev);
      }
    }
  }
  rawEvents.sort((a, b) => a.start.compareTo(b.start));

  final calendars = <Map<String, dynamic>>[
    if (sync.example.enabled)
      {'id': 'demo', 'provider': 'demo', 'name': 'Example Calendar'},
    for (final cal in sync.calendars.where((c) => c.enabled))
      {'id': cal.id, 'provider': cal.provider, 'name': cal.name},
  ];

  final seriesMap = <String, Map<String, dynamic>>{};
  final compactEvents = <Map<String, dynamic>>[];
  for (final ev in rawEvents) {
    final start = _orchEventStart(ev);
    if (start == null) continue;
    final dateStr = _ymd(start);
    if (ev.seriesId.isNotEmpty) {
      final key = '${ev.provider}:${ev.calendarId}:${ev.seriesId}';
      final entry = seriesMap.putIfAbsent(
        key,
        () => {
          'seriesId': ev.seriesId,
          'provider': ev.provider,
          'calendarId': ev.calendarId,
          'calendarName': _orchClip(ev.calendarName, 60),
          'title': _orchClip(ev.title, 80),
          if (ev.location.isNotEmpty) 'location': _orchClip(ev.location, 60),
          'weekdays': <int>{},
          'sampleDates': <String>[],
        },
      );
      (entry['weekdays'] as Set<int>).add(start.weekday);
      final samples = entry['sampleDates'] as List<String>;
      if (!start.isBefore(today) && samples.length < 6) samples.add(dateStr);
    }
    if (!start.isBefore(today)) {
      compactEvents.add({
        'eventId': ev.id,
        'seriesId': ev.seriesId,
        'provider': ev.provider,
        'calendarId': ev.calendarId,
        'calendarName': _orchClip(ev.calendarName, 60),
        'title': _orchClip(ev.title, 80),
        'date': dateStr,
        'weekday': start.weekday,
        'allDay': ev.allDay,
        if (!ev.allDay) 'startTime': DateFormat('HH:mm').format(start),
        if (_orchEventEnd(ev, start) case final end?) ...{
          'endDate': _ymd(ev.allDay ? _dayAfter(end, -1) : end),
          if (!ev.allDay) 'endTime': DateFormat('HH:mm').format(end),
        },
        if (ev.location.isNotEmpty) 'location': _orchClip(ev.location, 60),
      });
    }
  }

  final calendarSeries = [
    for (final s in seriesMap.values.take(40))
      {...s, 'weekdays': (s['weekdays'] as Set<int>).toList()..sort()},
  ];

  final activitiesById = <String, PackingListsRecord>{
    for (final doc in activityDocs)
      doc.id: PackingListsRecord.fromSnapshot(doc),
  };
  final templatesById = <String, ChecklistTemplatesRecord>{
    for (final doc in templateDocs)
      doc.id: ChecklistTemplatesRecord.fromSnapshot(doc),
  };

  final draftSources = <Map<String, Object>>[
    for (final act in activitiesById.values
        .where((a) => a.items.any((i) => i.name.trim().isNotEmpty))
        .take(12))
      {
        'id': 'activity/${act.reference.id}',
        'kind': act.leaveDate?.isAfter(today) == true
            ? 'upcoming activity'
            : 'past activity',
        'name': _orchClip(act.tripName, 100),
        if (act.activity.isNotEmpty) 'activity': _orchClip(act.activity, 40),
        if (act.leaveDate != null) 'date': _ymd(act.leaveDate!.toLocal()),
        'items': [
          for (final item in act.items.take(16))
            if (item.name.trim().isNotEmpty) _orchClip(item.name, 70),
        ],
      },
  ];

  return _OrchSnapshot(
    originals: {
      for (final doc in [...activityDocs, ...templateDocs])
        doc.reference.path: _docFingerprint(doc.data() as Map<String, dynamic>),
    },
    today: today,
    calendars: calendars,
    calendarSeries: calendarSeries,
    calendarEvents: compactEvents,
    rawEvents: rawEvents,
    activitiesById: activitiesById,
    templatesById: templatesById,
    draftSources: draftSources,
  );
}

List<PackItemStruct> _mergeItemStructs(
  List<PackItemStruct> base,
  Iterable<String> addNames, {
  Iterable<String> removeNames = const [],
}) {
  final removals = removeNames.map((s) => s.trim().toLowerCase()).toSet();
  final kept = <PackItemStruct>[];
  final seen = <String>{};
  for (final item in base) {
    final lower = item.name.trim().toLowerCase();
    if (removals.contains(lower)) continue;
    seen.add(lower);
    kept.add(item);
  }
  for (final raw in addNames) {
    final cleaned = _orchClip(raw, 72);
    final lower = cleaned.toLowerCase();
    if (cleaned.isEmpty || removals.contains(lower) || !seen.add(lower)) {
      continue;
    }
    kept.add(PackItemStruct(name: cleaned, packed: false));
  }
  return kept;
}

Future<Map<String, dynamic>> _callSpecialistDraft(
  String draftPrompt,
  String request,
  _OrchSnapshot snapshot, {
  required bool template,
}) async {
  final requested = _rankedTemplates(request, snapshot);
  final routed = _rankedTemplates(draftPrompt, snapshot);
  final named = routed.where(requested.contains).toList();
  final picked = named.isNotEmpty
      ? named
      : routed.isNotEmpty
          ? routed
          : requested;
  final sources = <Map<String, Object>>[
    for (final t in picked.take(30))
      {
        'id': 'template/${t.reference.id}',
        'kind': 'template',
        'name': _orchClip(t.name, 100),
        'activity': _orchClip(t.activity, 40),
        'items': [
          for (final i in t.items.take(16))
            if (i.name.trim().isNotEmpty) _orchClip(i.name, 70)
        ],
      },
    ...snapshot.draftSources.where((s) => s['kind'] != 'template'),
  ];
  final templateCount =
      sources.where((source) => source['kind'] == 'template').length;
  final result = await FirebaseFunctions.instance
      .httpsCallable(
    'packReadyAiTripDraft',
    options: HttpsCallableOptions(timeout: const Duration(seconds: 40)),
  )
      .call({
    'prompt': templateCount == 0
        ? _orchClip(draftPrompt, 500)
        : 'Name the checklist for its destination. ${_orchClip(draftPrompt, 450)}',
    'today': _ymd(snapshot.today),
    'sources': sources,
    'savedTemplateCount': templateCount,
    'pickSourceItems': true,
    if (template) 'templateMode': true,
  });
  final draft = Map<String, dynamic>.from(result.data as Map);
  for (final pick in (draft['sourceItems'] as List? ?? const [])) {
    if (pick is! Map ||
        !sources.any((source) =>
            source['id'] == pick['sourceId'] &&
            (source['items'] as List).contains(pick['itemName']))) {
      throw const FormatException('Unknown source item');
    }
  }
  return draft;
}

List<PackItemStruct> _itemsFromSpecialistDraft(
  Map<String, dynamic> draft,
  _OrchSnapshot snapshot, {
  List<String> extraItems = const [],
}) {
  final bySource = <String, List<PackItemStruct>>{
    for (final tpl in snapshot.templatesById.values)
      'template/${tpl.reference.id}': tpl.items,
    for (final act in snapshot.activitiesById.values)
      'activity/${act.reference.id}': act.items,
  };
  final picked = draft['sourceItems'];
  final base = <PackItemStruct>[];
  if (picked is List) {
    for (final pick in picked.whereType<Map>()) {
      final sid = pick['sourceId'];
      final name = pick['itemName'];
      if (sid is! String || name is! String) continue;
      final match = bySource[sid]
          ?.where((i) => _orchClip(i.name, 70) == name)
          .firstOrNull;
      if (match != null) {
        base.add(PackItemStruct.fromMap({...match.toMap(), 'packed': false}));
      }
    }
  }
  final starters =
      (draft['starterItems'] as List? ?? const []).whereType<String>();
  return _mergeItemStructs(base, [...starters, ...extraItems]);
}

typedef _CalendarTarget = ({PackReadyCalendarEventStruct event, bool excluded});

List<_CalendarTarget> _resolveCalendarTargets(
  Map<String, dynamic> action,
  _OrchSnapshot snapshot,
) {
  final provider = (action['provider'] as String? ?? '').trim();
  final calendarId = (action['calendarId'] as String? ?? '').trim();
  final seriesId = (action['seriesId'] as String? ?? '').trim();
  final eventId = (action['eventId'] as String? ?? '').trim();
  final titleMatch =
      (action['eventTitleMatch'] as String? ?? '').trim().toLowerCase();
  final scope = (action['scope'] as String? ?? 'series').trim();
  final weekdays = (action['weekdays'] as List? ?? const [])
      .whereType<num>()
      .map((n) => n.toInt())
      .toSet();
  final dates =
      (action['dates'] as List? ?? const []).whereType<String>().toSet();
  final excludedDates = (action['excludedDates'] as List? ?? const [])
      .whereType<String>()
      .toSet();

  final text = (action['_request'] ?? action['draftPrompt'] ?? '')
      .toString()
      .toLowerCase();
  final clocks = _wallClocks(text);
  final candidates = <PackReadyCalendarEventStruct>[];
  final rank = <PackReadyCalendarEventStruct, double>{};
  for (final ev in snapshot.rawEvents) {
    if (provider.isNotEmpty && ev.provider != provider ||
        calendarId.isNotEmpty && ev.calendarId != calendarId ||
        eventId.isNotEmpty && ev.id != eventId ||
        eventId.isEmpty && seriesId.isNotEmpty && ev.seriesId != seriesId)
      continue;
    final start = _orchEventStart(ev);
    if (start == null) continue;
    if (scope == 'dates') {
      if (!dates.contains(_ymd(start))) continue;
    } else if (start.isBefore(snapshot.today) ||
        scope == 'weekdays' && !weekdays.contains(start.weekday)) continue;
    if (seriesId.isEmpty && eventId.isEmpty) {
      if (titleMatch.isEmpty) continue;
      var score = _intentRank(titleMatch, ev.title);
      if (score == 0 &&
          titleMatch.length >= 5 &&
          ev.title.toLowerCase().startsWith(titleMatch.substring(0, 4)))
        score = .5;
      if (score < .5) continue;
      rank[ev] = score;
    }
    candidates.add(ev);
  }
  final many = RegExp(r'\b(?:both|all|each|every)\b').hasMatch(text);
  final result = <_CalendarTarget>[];
  for (final ev in candidates) {
    final start = _orchEventStart(ev)!;
    if (eventId.isEmpty && seriesId.isEmpty && !many) {
      final same =
          candidates.where((e) => _ymd(_orchEventStart(e)!) == _ymd(start));
      if (same.length > 1) {
        if (clocks.length == 1 &&
            start.hour * 60 + start.minute != clocks.single) continue;
        if (text.contains('afternoon') &&
                (start.hour < 12 || start.hour >= 18) ||
            text.contains('morning') && start.hour >= 12 ||
            text.contains('evening') && start.hour < 17) continue;
        if (same.any((e) => rank[e]! > rank[ev]!)) continue;
      }
    }
    result.add((event: ev, excluded: excludedDates.contains(_ymd(start))));
  }
  if (!many && eventId.isEmpty && seriesId.isEmpty && result.length > 1) {
    final identities = {
      for (final t in result)
        (
          t.event.provider,
          t.event.calendarId,
          t.event.seriesId.isEmpty ? t.event.id : t.event.seriesId
        )
    };
    if (scope == 'dates' ? result.length > dates.length : identities.length > 1)
      return [];
  }
  return result;
}

Future<_AiTurnRecord?> _runPackReadyOrchestrator(
  DocumentReference user,
  String prompt,
  void Function(String status) onStatus,
  bool Function() active,
  Future<bool> Function(List<_PlanChange> changes) confirm, [
  _IntentMemory? memory,
]) async {
  final createdAtMs = DateTime.now().millisecondsSinceEpoch;
  final turnId = const Uuid().v4();

  onStatus('Reading your calendars, activities, and templates…');
  final inputText = prompt;
  final page = packReadyAiContext(user);
  final snapshot = await _collectOrchestratorSnapshot(user);
  if (!active()) return null;
  if (memory != null && memory.pending.isNotEmpty) {
    // Run may keep the original text in the composer. Never replay an old
    // destructive request just because another unrelated sentence arrived.
    if (prompt.startsWith(memory.pending) && prompt != memory.pending) {
      prompt = prompt.substring(memory.pending.length).trim();
      if (prompt.isEmpty) prompt = memory.pending;
    }
    if (RegExp(
            r'\b(add|put|create|delete|remove|ditch|skip|move|update|change|cancel|set|remind|undo|stop|keep|show|forget|never mind|never mind that|leave|why|how|when|what|don[’\x27]t|ignore|abort|no|nope)\b',
            caseSensitive: false)
        .hasMatch(prompt)) {
      memory.clearQuestion();
    }
  }
  _intentFocus(snapshot, page, prompt, memory);
  if (memory != null && memory.pending.isNotEmpty && prompt != memory.pending) {
    prompt = '${memory.pending} $prompt';
  }

  onStatus('Planning actions with PackReady AI…');
  if (!active()) return null;
  final payload = snapshot.toPayload(prompt.length <= 500 ? prompt : inputText);
  final planRaw = await FirebaseFunctions.instance
      .httpsCallable(
        'packReadyAiOrchestrator',
        options: HttpsCallableOptions(timeout: const Duration(seconds: 45)),
      )
      .call(payload);
  if (!active()) return null;
  _AiTurnRecord noChanges(String message) => _AiTurnRecord(
        id: turnId,
        prompt: prompt,
        summary: message,
        createdAtMs: createdAtMs,
        undone: false,
        lines: const [],
        mutations: const [],
      );
  final plan = planRaw.data;
  const unsupported =
      'No supported changes found. Name the activity or template and the change you want.';
  if (plan is! Map || plan['actions'] is! List) return noChanges(unsupported);
  if (plan['partial'] == true ||
      plan['truncated'] == true ||
      (plan['rejectedActions'] is List &&
          (plan['rejectedActions'] as List).isNotEmpty)) {
    return noChanges(
        'The planner could not handle every step. Nothing was applied. Try separate requests.');
  }
  final raw = plan['actions'] as List;
  if (raw.length > 8 || raw.any((a) => a is! Map))
    return noChanges(unsupported);
  final actions =
      raw.cast<Map>().map((a) => Map<String, dynamic>.from(a)).toList();
  memory?.clearQuestion();
  _AiTurnRecord ask(String text) {
    if (memory != null) {
      memory.pending = prompt;
      memory.question = text;
    }
    return noChanges(text);
  }

  final summary = plan['summary'];
  final missing = plan['unresolved'];
  if ((missing != null && (missing is! List || missing.isNotEmpty)) ||
      (summary is String && summary.trim().endsWith('?'))) {
    return ask(summary is String && summary.trim().endsWith('?')
        ? summary.trim()
        : 'Which parts of the request should I apply? Nothing was changed.');
  }
  if (plan.containsKey('plannedCount') && plan['plannedCount'] != raw.length) {
    return ask(
        'The planner did not return every step. Which changes belong together?');
  }
  if (_wallClocks(prompt).isNotEmpty &&
      RegExp(r'\b(?:pacific|eastern|central|mountain|alaska|hawaii|(?:london|tokyo|new york|los angeles) time|[pecm][sd]?t|gmt|utc|(?:america|asia|australia|europe|africa|pacific)/[a-z_]+)\b',
              caseSensitive: false)
          .hasMatch(prompt)) {
    return ask('Which time should I use on this device (' +
        DateTime.now().timeZoneName +
        ')? Please give the local date and time.');
  }
  // Removing a reminder must never delete its list.
  if (RegExp(r'\b(?:remove|delete|clear|cancel|turn off|disable)\s+(?:the |my |that |this )?(?:\w+ ){0,3}(?:reminders?|alerts?)\b',
              caseSensitive: false)
          .hasMatch(prompt) &&
      !RegExp(r'\b(?:and|also|then|not|never)\b|n[’\x27]t\b|[;\n]',
              caseSensitive: false)
          .hasMatch(prompt) &&
      actions.length <= 1) {
    actions.clear();
  }
  try {
    final unresolved = _bindRequests(prompt, snapshot, actions, memory);
    if (unresolved != null) return ask(unresolved);
  } on FormatException catch (e) {
    return ask(e.message);
  }
  final gap = _completeRequests(prompt, snapshot, actions);
  if (gap != null) return ask(gap);
  if (actions.isEmpty) {
    final summary = plan['summary'];
    final target = _intentTarget(prompt, snapshot);
    if (target != null &&
        RegExp(r'^\s*(?:when|what time|what day|which day)\b',
                caseSensitive: false)
            .hasMatch(prompt)) {
      final record = snapshot.activitiesById[target]!;
      if (memory != null) memory.activities = [target];
      return noChanges('${record.tripName} · ${_activityScope(record)}');
    }
    if (summary is String && summary.trim().endsWith('?')) {
      return ask('No changes made. ${summary.trim()}');
    }
    return noChanges(unsupported);
  }
  for (final (i, a) in actions.indexed) {
    a['stepId'] ??= 'step-${i + 1}';
  }
  final sentIds = {for (final row in payload['activities'] as List) row['id']};
  final stepIds = <Object>{};
  for (final (i, action) in actions.indexed) {
    final type = action['type'];
    final stepId = action['stepId'];
    if (stepId != null &&
        (stepId is! String || stepId.trim().isEmpty || !stepIds.add(stepId))) {
      return noChanges('Duplicate planner step. Nothing was applied.');
    }
    if (!const {
      'set_reminder',
      'reschedule_activity',
      'delete_activities',
      'delete_templates',
      'edit_activity_items',
      'edit_template_items',
      'exclude_calendar_dates',
      'draft_calendar_events',
      'draft_activity',
      'draft_template'
    }.contains(type)) return noChanges(unsupported);
    for (final field in [
      'activityIds',
      'templateIds',
      'dates',
      'excludedDates',
      'addItems',
      'removeItems',
      'extraItems'
    ]) {
      final values = action[field];
      if (values == null) continue;
      if (values is! List ||
          values.any((v) =>
              v is! String ||
              v.trim().isEmpty ||
              (field == 'activityIds' && !sentIds.contains(v)) ||
              (field == 'templateIds' &&
                  !snapshot.templatesById.containsKey(v)) ||
              ((field == 'dates' || field == 'excludedDates') &&
                  _isoDay(v) == null))) {
        return noChanges(
            'Check the targets or dates in step ${i + 1}. Nothing was applied.');
      }
    }
    if (const {
          'edit_activity_items',
          'exclude_calendar_dates',
          'reschedule_activity',
          'set_reminder'
        }.contains(type) &&
        !sentIds.contains(action['activityId'])) return noChanges(unsupported);
    if (type == 'edit_template_items' &&
        !snapshot.templatesById.containsKey(action['templateId'])) {
      return noChanges(unsupported);
    }
    if (type == 'delete_activities' || type == 'delete_templates') {
      final ids =
          action[type == 'delete_activities' ? 'activityIds' : 'templateIds'];
      if (ids is! List || ids.isEmpty || ids.toSet().length != ids.length) {
        return noChanges(unsupported);
      }
    }
    if (type == 'edit_activity_items' || type == 'edit_template_items') {
      if ((action['addItems'] as List? ?? const []).isEmpty &&
          (action['removeItems'] as List? ?? const []).isEmpty) {
        return noChanges('Which items should change in step ${i + 1}?');
      }
    }
    if (type == 'draft_calendar_events') {
      final scope = action['scope'] ?? 'series';
      final days = action['weekdays'];
      if (!const {'dates', 'weekdays', 'series'}.contains(scope) ||
          (scope == 'weekdays' &&
              (days is! List ||
                  days.isEmpty ||
                  days.any((d) => d is! int || d < 1 || d > 7)))) {
        return noChanges('Which calendar dates or weekdays should I use?');
      }
    }
  }

  try {
    final normalized = _calendarActions(snapshot, prompt, actions);
    actions
      ..clear()
      ..addAll(normalized);
  } on FormatException catch (e) {
    return ask(e.message);
  }
  final calendarTargets = {
    for (final (i, action) in actions.indexed)
      if (action['type'] == 'draft_calendar_events')
        i: _resolveCalendarTargets(action, snapshot),
  };
  final draftResults = <int, Map<String, dynamic>>{};
  Future<String?> prepareDraft(int idx) async {
    final action = actions[idx];
    final label = switch (action['type']) {
      'draft_template' => 'template',
      'draft_calendar_events' => 'calendar activity',
      _ => 'activity',
    };
    try {
      final instruction = action['draftPrompt'];
      if (instruction is! String || instruction.trim().isEmpty)
        throw const FormatException();
      final draft = await _callSpecialistDraft(instruction, prompt, snapshot,
          template: label == 'template');
      if (draft['title'] is! String ||
          (draft['title'] as String).trim().isEmpty ||
          draft['starterItems'] is! List ||
          (draft['starterItems'] as List)
              .any((v) => v is! String || v.trim().isEmpty)) {
        throw const FormatException();
      }
      draftResults[idx] = draft;
      return null;
    } catch (_) {
      return '${idx + 1} ($label)';
    }
  }

  // Existing standalone fan-out is independent of calendar link mutations.
  final draftIndices = [
    for (final (i, action) in actions.indexed)
      if (action['type'] == 'draft_activity' ||
          action['type'] == 'draft_template')
        i,
  ];
  if (draftIndices.isNotEmpty) {
    onStatus(draftIndices.length == 1
        ? 'Drafting checklist with specialist AI…'
        : 'Drafting ${draftIndices.length} checklists in parallel…');
    if (!active()) return null;
    final failures = await Future.wait(draftIndices.map(prepareDraft));
    if (!active()) return null;
    final failed = failures.whereType<String>().join(', ');
    if (failed.isNotEmpty) {
      return noChanges(
          'Could not draft step $failed. Nothing was applied. Edit the request or try again.');
    }
  }

  final journal = _TurnJournal(snapshot);
  final changes = <_PlanChange>[];
  final itemEdits = <String, _ChecklistEdit>{};
  final plannedItems = <String, List<PackItemStruct>>{};
  final plannedCalendarLinks = <Map<String, dynamic>>[];

  void updateRecord(
    DocumentReference ref,
    Map<String, dynamic> Function(Map<String, dynamic>) fields,
    _PlanChange change,
  ) {
    changes.add(change);
    journal.stage(ref, 'edit', fields);
  }

  void deleteRecord(DocumentReference ref, _PlanChange change) {
    changes.add(change);
    journal.stage(ref, 'delete', (_) => const {});
  }

  void createActivity(
    DocumentReference ref, {
    required _PlanChange change,
    required String title,
    required List<PackItemStruct> items,
    required DateTime start,
    required DateTime? end,
    required bool allDay,
    required bool recurring,
    PackReadyCalendarEventStruct? event,
    String? eventKey,
    List<int>? weekdays,
    List<String>? excludedDates,
    Map<String, dynamic>? recurrence,
    String? place,
  }) {
    changes.add(change);
    final fields = packingListCreationData(
      tripName: title,
      activity: 'Custom',
      leaveDate: start,
      endTime: end,
      calendarAllDay: allDay,
      location: event?.location ?? place,
      recurring: recurring,
      items: items,
      calendarEventKey: eventKey,
      calendarId: event?.calendarId,
      calendarEventId: event?.id,
      calendarEventTitle: event?.title,
      calendarSource: event?.provider ?? packReadyCalendarSource,
      calendarWeekdays: weekdays,
      calendarExcludedDates: excludedDates,
    );
    if (recurrence != null) fields.addAll(recurrence);
    journal.stage(ref, 'create', (_) => fields);
    if (event != null) {
      plannedCalendarLinks.add(fields);
      final targets = recurring
          ? snapshot.rawEvents
              .where((ev) => _matchesCalendarLink(ev, fields))
              .toList()
          : [event];
      journal.calendarConflicts.add(
        (data) =>
            (recurring &&
                _matchesCalendarLink(
                  event,
                  data,
                  ruleWeekdays: weekdays ?? const [],
                )) ||
            targets.any((ev) => _matchesCalendarLink(ev, data)),
      );
    }
  }

  void createTemplate(
    String title,
    String activity,
    List<PackItemStruct> items,
  ) {
    final ref = ChecklistTemplatesRecord.createDoc(user);
    changes.add(
      _PlanChange(
        'Create',
        title,
        'Saved template · ${_itemCount(items.length)}',
        _itemDetails(items),
        icon: 'inventory',
      ),
    );
    final now = Timestamp.now();
    journal.stage(
        ref,
        'create',
        (_) => {
              ...createChecklistTemplatesRecordData(
                name: title,
                activity: activity.isEmpty ? 'Custom' : activity,
                starterName: title,
              ),
              ...mapToFirestore({
                'createdTime': now,
                'updatedTime': now,
                'items': getPackItemListFirestoreData(items),
              }),
            });
  }

  List<ChecklistTemplatesRecord> sourceTemplates(Map<String, dynamic> draft) =>
      [
        for (final sourceId in {
          for (final pick
              in (draft['sourceItems'] as List? ?? const []).whereType<Map>())
            if (pick['sourceId'] case final String id)
              if (id.startsWith('template/')) id.substring(9),
        })
          if (snapshot.templatesById[sourceId] case final template?) template,
      ];

  _PlanChange draftChange(
    List<ChecklistTemplatesRecord> sources,
    String title,
    String target,
    String scope,
    List<PackItemStruct> items, {
    List<PackItemStruct> before = const [],
    List<DateTime> occurrences = const [],
    String? groupKey,
    bool personal = false,
  }) {
    final templateIds =
        sources.map((template) => template.reference.id).toList()..sort();
    return _PlanChange(
      personal ? 'Create' : 'Apply',
      personal || sources.isNotEmpty ? _checklistTitle(target) : title,
      sources.isEmpty
          ? 'Draft checklist'
          : 'Based on ${sources.map((template) => template.name).join(', ')}',
      _deltaDetails(_itemDelta(before, items)),
      icon: 'link',
      target: target,
      targetScope: scope,
      occurrences: occurrences,
      groupKey:
          groupKey == null ? null : jsonEncode([groupKey, ...templateIds]),
    );
  }

  String calendarGroup(PackReadyCalendarEventStruct event) => jsonEncode([
        event.provider,
        event.calendarId,
        event.seriesId.isNotEmpty ? event.seriesId : event.title,
        event.seriesId.isNotEmpty,
      ]);

  _PlanChange activityLink(
    PackingListsRecord record,
    ChecklistTemplatesRecord template,
    bool unlink,
    List<String> details,
  ) {
    final data = record.snapshotData;
    final key = data['calendarEventKey'];
    final isSeries = key is String &&
        (key.startsWith('series:') || key.contains(':series:'));
    final start = record.leaveDate?.toLocal();
    final weekdays = (data['calendarWeekdays'] as List? ?? const []).toSet();
    final excluded =
        (data['calendarExcludedDates'] as List? ?? const []).toSet();
    final dates = isSeries
        ? [
            for (final event in snapshot.rawEvents)
              if (event.seriesId.isNotEmpty &&
                  _orchCalendarEventKey(event, series: true) == key)
                if (_orchEventStart(event) case final date?)
                  if (!date.isBefore(snapshot.today) &&
                      (weekdays.isEmpty || weekdays.contains(date.weekday)) &&
                      !excluded.contains(_ymd(date)))
                    date,
          ]
        : <DateTime>[if (start != null) start];
    dates.sort();
    return _PlanChange(
      unlink ? 'Unlink' : 'Apply',
      unlink ? template.name : _checklistTitle(record.tripName),
      unlink ? 'Remove template items' : 'Based on ${template.name}',
      details,
      icon: unlink ? 'unlink' : 'link',
      target: record.tripName,
      targetScope: _activityScope(record),
      occurrences: dates,
      groupKey: key == null && record.recurring
          ? 'existing-personal/${template.reference.id}'
          : null,
    );
  }

  final lines = <_OrchResultLine>[];
  final deletedActivityIds = <String>{};

  for (var i = 0; i < actions.length; i++) {
    final action = actions[i];
    final priorCount = changes.length;
    final type = action['type'] as String? ?? '';
    switch (type) {
      case 'set_reminder':
        final problem = _reminderStep(action['_clause'] as String? ?? prompt,
            action, snapshot, updateRecord, lines);
        if (problem != null) return ask(problem);
        journal.explicitReminders.add(action['activityId'] as String);
      case 'delete_activities':
        final ids = (action['activityIds'] as List).cast<String>();
        if (ids.isEmpty ||
            ids.any((id) => !snapshot.activitiesById.containsKey(id))) {
          return noChanges(
              'An activity in step ${i + 1} is no longer available.');
        }
        for (final id in ids) {
          final record = snapshot.activitiesById[id]!;
          deletedActivityIds.add(id);
          deleteRecord(
            record.reference,
            _PlanChange(
              'Delete',
              record.tripName,
              'Activity · ${_activityScope(record)}',
              _itemDetails(plannedItems[record.reference.path] ?? record.items),
              icon: 'delete',
            ),
          );
        }
        lines.add(_OrchResultLine(
            'delete',
            'Deleted ${ids.length} ${ids.length == 1 ? 'activity' : 'activities'} · '
                '${changes.skip(priorCount).map((c) => c.title).join(', ')}'));

      case 'delete_templates':
        final ids = (action['templateIds'] as List).cast<String>();
        if (ids.isEmpty ||
            ids.any((id) => !snapshot.templatesById.containsKey(id))) {
          return noChanges(
              'A template in step ${i + 1} is no longer available.');
        }
        for (final id in ids) {
          final tpl = snapshot.templatesById[id]!;
          deleteRecord(
            tpl.reference,
            _PlanChange(
              'Delete',
              tpl.name,
              'Delete saved template · ${tpl.activity}',
              _itemDetails(plannedItems[tpl.reference.path] ?? tpl.items),
              icon: 'delete',
            ),
          );
        }
        lines.add(
          _OrchResultLine(
            'delete',
            'Deleted ${ids.length} ${ids.length == 1 ? 'template' : 'templates'}',
          ),
        );

      case 'edit_activity_items':
      case 'edit_template_items':
        final activity = type == 'edit_activity_items';
        final record =
            activity ? snapshot.activitiesById[action['activityId']] : null;
        final tpl =
            activity ? null : snapshot.templatesById[action['templateId']];
        final ref = record?.reference ?? tpl?.reference;
        if (ref == null) {
          return noChanges('The list in step ${i + 1} is no longer available.');
        }
        final edit = itemEdits.putIfAbsent(
            ref.path,
            () => _ChecklistEdit(ref, record?.snapshotData ?? tpl!.snapshotData,
                record?.items ?? tpl!.items, action));
        final issue = edit.compose(action, prompt, record?.items ?? tpl!.items);
        if (issue != null) return noChanges(issue);
        final items = edit.rows;
        journal.stage(
            ref,
            'edit',
            (_) => {
                  'items': items,
                  if (activity)
                    'completed': items.isNotEmpty &&
                        items.every((item) => item['packed'] == true)
                  else
                    'updatedTime': Timestamp.now(),
                });
        // Review once, after the last step targeting this list.
        continue;

      case 'exclude_calendar_dates':
        final record = snapshot.activitiesById[action['activityId']];
        if (record == null || !_linkedSeries(record.snapshotData)) break;
        final dates = (action['dates'] as List).cast<String>().toSet();
        final stop =
            (action['stopWeekdays'] as List? ?? []).cast<int>().toSet();
        final cutoff = _isoDay(action['effectiveFrom']) ?? snapshot.today;
        final data = record.snapshotData;
        final prior = (data['calendarExcludedDates'] as List? ?? [])
            .whereType<String>()
            .toSet();
        final newDates = dates.difference(prior);
        final events = _seriesEvents(snapshot, data);
        final update = <String, dynamic>{};
        if (stop.isNotEmpty) {
          final restrict =
              Map<String, dynamic>.from(data['calendarSkipFrom'] as Map? ?? {});
          for (final day in stop) {
            final current = _isoDay(restrict['$day']);
            if (current == null || current.isAfter(cutoff))
              restrict['$day'] = _ymd(cutoff);
          }
          if (!events.any((e) {
            final t = _orchEventStart(e)!;
            return !t.isBefore(cutoff) && stop.contains(t.weekday);
          })) return noChanges('Which future occurrences should I stop?');
          update['calendarSkipFrom'] = restrict;
        } else {
          if (newDates.isEmpty) break;
          final scheduled =
              events.map((e) => _ymd(_orchEventStart(e)!)).toSet();
          if (!scheduled.containsAll(newDates)) {
            return noChanges(
                'I could not match ${newDates.difference(scheduled).join(", ")} on ${record.tripName}. Which occurrence should I use?');
          }
          update['calendarExcludedDates'] = {...prior, ...newDates}.toList()
            ..sort();
        }
        _reanchor(snapshot, record, update);
        journal.stage(record.reference, 'exclude', (_) => update);
        final details = stop.isEmpty
            ? [for (final d in newDates) 'Skip $d']
            : [
                'Stop ${stop.length == 7 ? "all days" : stop.map((n) => _weekdays[n - 1]).join(", ")} from ${_ymd(cutoff)}'
              ];
        changes.add(_PlanChange(
            'Update',
            record.tripName,
            'Skip Stow packing dates · ${_activityScope(record)} · Calendar event unchanged',
            details));
        lines.add(_OrchResultLine(
            'edit', '${record.tripName} · ${details.join(", ")}'));
      case 'reschedule_activity':
        final record = snapshot.activitiesById[action['activityId']];
        if (record == null) break;
        final rawData = record.snapshotData;
        final linked = _linkedSeries(rawData);
        final sourceDates =
            (action['dates'] as List? ?? []).cast<String>().toSet();
        final scopedItems = action['occurrenceItems'] == true;
        final boundary = _isoDay(action['effectiveFrom']);
        if (!linked &&
            (rawData['calendarEventKey'] as String? ?? '').isNotEmpty) {
          return noChanges(
              'This list follows a calendar event. Which Stow date should have a separate packing list?');
        }
        if (!linked) {
          final fields = _moveFields(record, action,
              record.leaveDate?.toLocal(), calendarActivityEnd(record));
          if (fields == null)
            return noChanges(
                'Which date and time should I move this activity to?');
          final window = (
            start: fields['leaveDate'] as DateTime,
            end: fields['endTime'] as DateTime,
            allDay: fields['calendarAllDay'] == true
          );
          final when = _activityWhen(window, repeat: false);
          updateRecord(
              record.reference,
              (_) => fields,
              _PlanChange('Update', record.tripName,
                  '${_activityScope(record)} → $when', ['Move to $when']));
          lines.add(
              _OrchResultLine('edit', 'Moved ${record.tripName} to $when'));
          break;
        }
        final occurrences = _seriesEvents(snapshot, rawData);
        if (sourceDates.isEmpty && boundary == null && !scopedItems) {
          final next = occurrences
              .where((e) => !_orchEventStart(e)!.isBefore(snapshot.today))
              .firstOrNull;
          if (next != null) sourceDates.add(_ymd(_orchEventStart(next)!));
        }
        final targets = occurrences
            .where((e) => boundary != null
                ? !_orchEventStart(e)!.isBefore(boundary)
                : sourceDates.contains(_ymd(_orchEventStart(e)!)))
            .toList();
        if (targets.isEmpty ||
            boundary == null && targets.length != sourceDates.length ||
            targets.length > 1 && action['date'] != null && boundary == null) {
          return noChanges('Which occurrence should I change?');
        }
        final shift = boundary != null && !scopedItems;
        if (shift &&
            (action['date'] != null ||
                _clockMinutes(action['startTime']) == null)) {
          return ask(
              'Which local packing time should apply from this date onward?');
        }
        final prior = (rawData['calendarExcludedDates'] as List? ?? [])
            .whereType<String>();
        final override = <String, dynamic>{
          if (boundary == null)
            'calendarExcludedDates': {...prior, ...sourceDates}.toList()..sort()
          else
            'calendarUntil': _ymd(boundary),
        };
        final items = record.items;
        final remove = <String>[];
        for (final name
            in (action['removeItems'] as List? ?? []).cast<String>()) {
          final canonical = _intentItem(name, items);
          if (canonical == null)
            return noChanges(
                'Which item on ${record.tripName} should I remove?');
          remove.add(canonical);
        }
        final updated = _mergeItemStructs(
            items, (action['addItems'] as List? ?? []).cast<String>(),
            removeNames: remove);
        final details = _deltaDetails(_itemDelta(items, updated));
        if (scopedItems && details.isEmpty) break;
        _reanchor(snapshot, record, override);
        journal.stage(record.reference, 'exclude', (_) => override);
        for (final ev in boundary == null ? targets : targets.take(1)) {
          final original = _orchEventStart(ev)!;
          final end = _orchEventEnd(ev, original);
          final moved = scopedItems || shift
              ? <String, dynamic>{
                  'leaveDate': original,
                  'endTime': end,
                  'calendarAllDay': ev.allDay,
                  'calendarSource': ev.provider,
                  'calendarId': ev.calendarId,
                  'calendarEventId': ev.id,
                  'calendarEventTitle': ev.title,
                  'calendarEventKey':
                      _orchCalendarEventKey(ev, series: boundary != null),
                  if (boundary != null) ...{
                    'calendarFrom': _ymd(boundary),
                    if (rawData['calendarPackingMinute'] != null)
                      'calendarPackingMinute': rawData['calendarPackingMinute'],
                    for (final k in [
                      'calendarUntil',
                      'calendarWeekdays',
                      'calendarExcludedDates',
                      'calendarSkipFrom'
                    ])
                      if (rawData[k] != null) k: rawData[k],
                  }
                }
              : _moveFields(record, action, original, end);
          if (moved == null)
            return noChanges(
                'What day and time should I move this occurrence to?');
          if (shift) {
            final fields = _moveFields(record, action, original, end);
            if (fields == null)
              return ask('Which time should I use for this packing list?');
            moved.addAll(fields);
            moved['calendarPackingMinute'] = _clockMinutes(action['startTime']);
          } else if (scopedItems && rawData['calendarPackingMinute'] is int) {
            final time = calendarPackingStart(rawData, original);
            moved.addAll({
              'calendarPackingMinute': rawData['calendarPackingMinute'],
              'calendarAllDay': false,
              'leaveDate': time,
              'endTime': time.add(ev.allDay || end == null
                  ? const Duration(hours: 1)
                  : end.difference(original))
            });
          }
          final start = moved['leaveDate'] as DateTime;
          final lead = rawData['reminderLeadMinutes'];
          final fields = <String, dynamic>{
            for (final k in ['tripName', 'activity', 'location'])
              if (rawData[k] != null) k: rawData[k],
            ...moved,
            'createdTime': Timestamp.now(),
            'recurring': boundary != null,
            'items': getPackItemListFirestoreData(updated),
            'completed':
                updated.isNotEmpty && updated.every((item) => item.packed),
            'repeatOriginalDate': _ymd(original),
            'calendarParentId': record.reference.id,
            'originEventKey': _orchCalendarEventKey(ev, series: false),
            'originCalendarSource': ev.provider,
            'reminderQueuedMs': <int>[],
            if (lead is int) ...{
              'reminderLeadMinutes': lead,
              'reminderTime': packingReminderAt(start, lead)
            },
            if (rawData['reminderNote'] != null)
              'reminderNote': rawData['reminderNote'],
          };
          final ref = PackingListsRecord.createDoc(user);
          journal.stage(ref, 'create', (_) => fields);
          final when = DateFormat('yyyy-MM-dd HH:mm').format(start);
          final scope = boundary != null
              ? 'From ${_ymd(boundary)}'
              : '${_ymd(original)} only';
          changes.add(_PlanChange(
              'Update',
              record.tripName,
              '$scope · Stow packing list · ${ev.calendarName} event unchanged',
              scopedItems
                  ? details
                  : [
                      shift
                          ? 'Packing time on each matching date · ' +
                              _wallTime(start.hour * 60 + start.minute)
                          : 'Move to $when',
                      ..._itemDetails(updated)
                    ]));
          lines.add(
              _OrchResultLine('edit', '${record.tripName} · $scope · $when'));
        }
      case 'draft_calendar_events':
        final matched = calendarTargets[i]!;
        if (matched.isEmpty)
          return noChanges('Which calendar event, date and time should I use?');
        if (action['scope'] == 'dates' &&
            (action['dates'] as List? ?? const []).any((date) => !matched.any(
                (target) => _ymd(_orchEventStart(target.event)!) == date))) {
          return noChanges(
              'Some requested calendar dates were not found. Nothing was applied.');
        }
        final savedLinks = snapshot.activitiesById.values
            .where(
              (record) => !deletedActivityIds.contains(record.reference.id),
            )
            .map((record) => record.snapshotData)
            .toList();
        final unlinked = <PackReadyCalendarEventStruct>[];
        final seen = <(String, String, String)>{};
        var skipped = 0;
        for (final (event: event, excluded: excluded) in matched) {
          if (!seen.add((event.provider, event.calendarId, event.id))) continue;
          final existing = savedLinks
              .where((data) => _matchesCalendarLink(event, data))
              .firstOrNull;
          if (existing != null) {
            changes.add(
              _PlanChange(
                'Already linked',
                event.title,
                [event.calendarName, _docDisplayName(existing)]
                    .whereType<String>()
                    .where((text) => text.isNotEmpty)
                    .join(' · '),
                const [],
                icon: 'link',
                occurrences: [_orchEventStart(event)!],
                groupKey: calendarGroup(event),
              ),
            );
            skipped++;
          } else if (!excluded &&
              !plannedCalendarLinks.any(
                (data) => _matchesCalendarLink(event, data),
              )) {
            unlinked.add(event);
          }
        }
        if (skipped > 0) {
          lines.add(
            _OrchResultLine(
              'skip',
              '$skipped calendar ${skipped == 1 ? 'event was' : 'events were'} already linked.',
            ),
          );
        }
        if (unlinked.isEmpty) break;

        if (!active()) return null;
        onStatus('Drafting calendar checklist…');
        final failure = await prepareDraft(i);
        if (!active()) return null;
        if (failure != null) {
          return noChanges(
              'Could not draft step $failure. Nothing was applied.');
        }
        final draft = draftResults[i]!;
        final sources = sourceTemplates(draft);
        final extraItems = (action['extraItems'] as List? ?? const [])
            .whereType<String>()
            .toList();
        final title = _orchClip(
          (draft['title'] as String?) ??
              (action['label'] as String? ?? 'New activity'),
          72,
        );
        final items = _itemsFromSpecialistDraft(
          draft,
          snapshot,
          extraItems: extraItems,
        );
        if (items.isEmpty)
          return noChanges(
              'Step ${i + 1} returned no checklist items. Nothing was applied.');
        final scope = (action['scope'] as String? ?? 'series').trim();
        final weekdays = ((action['weekdays'] as List? ?? const [])
            .whereType<num>()
            .map((n) => n.toInt())
            .where((d) => d >= 1 && d <= 7)
            .toSet()
            .toList())
          ..sort();
        final excludedDates = ((action['excludedDates'] as List? ?? const [])
            .whereType<String>()
            .where((d) => _isoDay(d) != null)
            .toSet()
            .toList())
          ..sort();

        var created = 0;
        void stageEvents(
          List<PackReadyCalendarEventStruct> events, {
          List<int>? ruleWeekdays,
          List<String>? ruleExclusions,
        }) {
          final first = events.first;
          final start = _orchEventStart(first)!;
          final end = _orchEventEnd(first, start);
          final recurring = ruleWeekdays != null;
          final ref = PackingListsRecord.createDoc(user);
          createActivity(
            ref,
            change: draftChange(
              sources,
              title,
              first.title,
              [
                first.calendarName,
                if (!recurring)
                  first.allDay
                      ? 'All day'
                      : DateFormat('yyyy-MM-dd HH:mm').format(start),
                if (recurring)
                  ruleWeekdays.isEmpty
                      ? 'Recurring series'
                      : ruleWeekdays
                          .map((day) => _weekdays[day - 1])
                          .join(', '),
                if (recurring && excludedDates.isNotEmpty)
                  'Skip ${excludedDates.map(_planDate).join(', ')}',
              ].where((text) => text.isNotEmpty).join(' · '),
              items,
              occurrences:
                  events.map((event) => _orchEventStart(event)!).toList()
                    ..sort(),
              groupKey: calendarGroup(first),
            ),
            title: title,
            items: items,
            start: start,
            end: end,
            allDay: first.allDay,
            recurring: recurring,
            event: first,
            eventKey: _orchCalendarEventKey(first, series: recurring),
            weekdays: ruleWeekdays,
            excludedDates: ruleExclusions,
          );
          created++;
        }

        final bySeries = <String, List<PackReadyCalendarEventStruct>>{};
        for (final event in unlinked) {
          if ((scope == 'series' || scope == 'weekdays') &&
              event.seriesId.isNotEmpty) {
            bySeries.putIfAbsent(calendarGroup(event), () => []).add(event);
          } else {
            stageEvents([event]);
          }
        }
        final ruleWeekdays = scope == 'weekdays' ? weekdays : const <int>[];
        final links = [...savedLinks, ...plannedCalendarLinks];
        for (final series in bySeries.values) {
          final overlapsRule = links.any(
            (data) => _matchesCalendarLink(
              series.first,
              data,
              ruleWeekdays: ruleWeekdays,
            ),
          );
          final group = calendarGroup(series.first);
          final exclusions = {
            ...excludedDates,
            for (final event in snapshot.rawEvents)
              if (calendarGroup(event) == group &&
                  links.any((data) => _matchesCalendarLink(event, data)))
                _ymd(_orchEventStart(event)!),
          };
          if (overlapsRule ||
              series.any(
                (event) => exclusions.contains(_ymd(_orchEventStart(event)!)),
              )) {
            // Fill gaps as individual occurrences when another recurring
            // rule could cover the same weekdays in the future.
            for (final event in series) {
              stageEvents([event]);
            }
          } else {
            stageEvents(
              series,
              ruleWeekdays: ruleWeekdays,
              ruleExclusions: exclusions.toList()..sort(),
            );
          }
        }
        lines.add(
          _OrchResultLine(
            'create',
            'Created $created ${created == 1 ? 'activity' : 'activities'} for $title.',
          ),
        );

      case 'draft_activity':
        final draft = draftResults[i];
        if (draft == null) break;
        final sources = sourceTemplates(draft);
        final title = _orchClip(
          (action['title'] as String?) ??
              (draft['title'] as String?) ??
              'New activity',
          72,
        );
        final items = _itemsFromSpecialistDraft(draft, snapshot);
        if (items.isEmpty &&
            (action['alsoSaveTemplate'] == true ||
                RegExp(r'\b(?:bring|pack|include|items?|gear)\b',
                            caseSensitive: false)
                        .hasMatch(prompt) &&
                    !RegExp(r'\b(?:without|empty|no)\b', caseSensitive: false)
                        .hasMatch(prompt))) {
          return noChanges('Which items should I include on $title?');
        }
        final excluded = (action['excludedDates'] as List? ?? const [])
            .whereType<String>()
            .toSet();
        final schedule = action['schedule'];
        if (schedule != null && schedule is! Map) {
          return noChanges('Which date and time should I use?');
        }
        final primary = schedule is Map ? schedule : null;
        final specialist = draft['repeatRule'];
        final typed = primary?.containsKey('weekdays') == true;
        if (typed && primary!['weekdays'] is! List ||
            !typed && specialist != null && specialist is! Map) {
          return noChanges('Which dates should I repeat?');
        }
        final repeating = typed
            ? (primary!['weekdays'] as List).isNotEmpty
            : specialist != null;
        final timing = <dynamic, dynamic>{
          if (!typed && specialist is Map) ...specialist,
          if (!typed)
            for (final key in ['startTime', 'endTime', 'endDate'])
              if (draft[key] != null) key: draft[key],
          if (repeating &&
              specialist is Map &&
              specialist['dayExceptions'] is List)
            'dayExceptions': specialist['dayExceptions'],
          if (primary != null) ...primary,
          if (action['date'] != null) 'startDate': action['date'],
        };
        final instruction =
            actions.length == 1 ? prompt : action['draftPrompt'] as String;
        if (!typed) {
          var clocks = _wallClocks(instruction);
          if (clocks.isEmpty && actions.length == 1) {
            clocks = _wallClocks(action['draftPrompt'] as String);
          }
          if (clocks.contains(-1) ||
              clocks.length > 2 ||
              (clocks.length == 2 &&
                  !RegExp(r'\b(?:until|to|through)\b|[-–]',
                          caseSensitive: false)
                      .hasMatch(instruction))) {
            return noChanges('What start and end times should I use?');
          }
          if (clocks.isNotEmpty)
            timing['startTime'] ??= _wallTime(clocks.first);
          if (clocks.length == 2) timing['endTime'] ??= _wallTime(clocks.last);
          if (!repeating &&
              timing['endDate'] == null &&
              RegExp(r'\b(?:until|through|to)\b', caseSensitive: false)
                  .hasMatch(instruction)) {
            final bounds = _calendarDays(instruction, snapshot.today);
            if (bounds.length == 2) timing['endDate'] = _ymd(bounds.last);
          }
        }
        final first = _isoDay(timing['startDate'] ?? draft['activityDate']);
        final last = _isoDay(timing['endDate']);
        final from = _clockMinutes(timing['startTime']);
        final to = _clockMinutes(timing['endTime']);
        final rule = repeating ? _RepeatRule.fromJson(timing) : null;
        if (first == null)
          return noChanges('What date or repeat date range should I use?');
        if ((repeating && rule == null) ||
            (timing['endDate'] != null &&
                (last == null || last.isBefore(first))) ||
            (timing['startTime'] != null && from == null) ||
            (timing['endTime'] != null &&
                (to == null ||
                    from == null ||
                    (from == to && (last == null || last == first))))) {
          return noChanges(
              'Check the dates, weekdays and start and end times. Nothing was applied.');
        }
        if (!typed &&
            rule == null &&
            RegExp('\\b(?:weekly|recurring|every\\s+(?:day|week|$_dayPattern)|(?:$_dayPattern)s)\\b',
                    caseSensitive: false)
                .hasMatch(instruction) &&
            !RegExp(r'\b(?:not|no|non)[ -](?:a )?(?:weekly|recurring|repeat)',
                    caseSensitive: false)
                .hasMatch(instruction)) {
          return noChanges('Which weekdays and date range should I repeat?');
        }
        final omissions = timing['excludedDates'];
        if (omissions != null) {
          if (omissions is! List || omissions.any((v) => _isoDay(v) == null)) {
            return noChanges('Which dates should I skip?');
          }
          excluded.addAll(omissions.cast<String>());
        }
        final dates = (rule?.expand() ?? [first])
            .where((day) => !excluded.contains(_ymd(day)))
            .toList();
        if (dates.isEmpty) break;
        final family = rule == null ? null : const Uuid().v4();
        for (final day in dates) {
          final window = rule?.windowOn(day) ??
              _activityWindow(day, last ?? day, from, to);
          var dayItems = items;
          for (final exception
              in (timing['dayExceptions'] as List? ?? const [])) {
            final date = _isoDay(exception['date']);
            final weekday = exception['weekday'];
            if (date == null &&
                (exception['date'] != null ||
                    weekday is! int ||
                    weekday < 1 ||
                    weekday > 7)) {
              return noChanges('Which date or weekday needs different items?');
            }
            if (date != null ? date == day : weekday == day.weekday) {
              dayItems = _mergeItemStructs(dayItems,
                  (exception['addItems'] as List? ?? const []).cast<String>(),
                  removeNames: (exception['removeItems'] as List? ?? const [])
                      .cast<String>());
            }
          }
          if (dayItems.isEmpty)
            return noChanges('Which items should I include on ${_ymd(day)}?');
          createActivity(
            PackingListsRecord.createDoc(user),
            change: draftChange(
              sources,
              title,
              title,
              'Personal activity · ${_activityWhen(window, repeat: rule != null)}',
              dayItems,
              occurrences: rule == null ? const [] : [day],
              groupKey: rule == null ? null : 'personal/$i',
              personal: true,
            ),
            title: title,
            items: dayItems,
            start: window.start,
            end: window.end,
            allDay: window.allDay,
            recurring: rule != null,
            place: action['location'] as String?,
            recurrence: rule == null
                ? null
                : {
                    'repeatSeriesId': family,
                    'repeatOriginalDate': _ymd(day),
                    'repeatRule': {
                      for (final key in [
                        'weekdays',
                        'startTime',
                        'endTime',
                        'startDate',
                        'endDate',
                        'excludeHolidays',
                        'dayExceptions'
                      ])
                        if (timing[key] != null) key: timing[key],
                      if (excluded.isNotEmpty)
                        'excludedDates': excluded.toList()..sort(),
                    },
                  },
          );
        }
        lines.add(_OrchResultLine(
          'create',
          rule == null
              ? 'Created $title (${items.length} items · ${_ymd(dates.single)})'
              : 'Created $title (${items.length} base items · ${dates.length} dates)',
        ));
        if (action['alsoSaveTemplate'] == true) {
          createTemplate(title, 'Custom', items);
        }

      case 'draft_template':
        final draft = draftResults[i];
        if (draft == null) break;
        final title = _orchClip(
          (action['title'] as String?) ??
              (draft['title'] as String?) ??
              'New template',
          72,
        );
        final items = _itemsFromSpecialistDraft(draft, snapshot);
        if (items.isEmpty)
          return noChanges(
              'Step ${i + 1} returned no checklist items. Nothing was applied.');
        final activity = _orchClip(
          (action['activity'] as String?) ?? 'Custom',
          40,
        );
        createTemplate(title, activity, items);
        lines.add(
          _OrchResultLine(
            'create',
            'Created template $title (${items.length} items)',
          ),
        );
    }
    if (changes.length == priorCount) {
      return noChanges(
          'Step ${i + 1} matched no usable changes. Nothing was applied. Check the target, items and dates.');
    }
  }

  for (final edit in itemEdits.values) {
    final ref = edit.ref;
    final activity = ref.parent.id == 'packingLists';
    final record = activity ? snapshot.activitiesById[ref.id] : null;
    final tpl = activity ? null : snapshot.templatesById[ref.id];
    final delta = edit.delta;
    final details = [
      for (final added in delta.add) '+ $added',
      for (final item
          in _itemDetails([for (final i in edit.removed) edit.before[i]]))
        '− $item',
    ];
    if (details.isEmpty) {
      final patch = journal.writes[ref.path]!.patch!;
      patch.remove('items');
      patch.remove(activity ? 'completed' : 'updatedTime');
      if (patch.isEmpty) journal.writes.remove(ref.path);
      continue;
    }
    final source = record == null
        ? null
        : _namedTemplate(
            edit.action, prompt, snapshot, delta.add, delta.remove);
    final title = record?.tripName ?? tpl!.name;
    changes.add(source == null
        ? _PlanChange(
            'Update',
            title,
            record == null ? 'Edit saved template' : _activityScope(record),
            details,
            icon: activity ? 'edit' : 'inventory')
        : activityLink(record!, source, delta.add.isEmpty, details));
    lines
        .add(_OrchResultLine('edit', 'Updated $title (${details.join(', ')})'));
  }

  _AiTurnRecord turnFor(List<_AiDocMutation> mutations) => _AiTurnRecord(
        id: turnId,
        prompt: prompt,
        summary: journal.writes.isNotEmpty
            ? 'Applied ${mutations.length} ${mutations.length == 1 ? "change" : "changes"}.'
            : changes.isEmpty
                ? 'No changes to apply.'
                : 'All matched calendar events are already linked.',
        createdAtMs: createdAtMs,
        undone: false,
        lines: changes.isEmpty ? const [] : lines,
        mutations: mutations,
      );
  if (changes.isEmpty) {
    return noChanges('The lists already match the requested changes.');
  }
  if (!active()) return null;
  // Leave one write for the durable Undo record in the same transaction.
  if (journal.writes.length > 499) {
    throw FirebaseFunctionsException(
      code: 'invalid-argument',
      message:
          'This plan changes too many records at once. Try a shorter date range.',
    );
  }
  for (final entry in journal.writes.values) {
    if (entry.patch == null) continue;
    final ref = entry.ref;
    final projected = ref.parent.id == 'packingLists'
        ? snapshot.activitiesById[ref.id]?.snapshotData
        : snapshot.templatesById[ref.id]?.snapshotData;
    if (projected == null ||
        _docFingerprint(projected) == snapshot.originals[ref.path]) {
      return noChanges(
          'The changes to this list cancel out. Nothing was applied.');
    }
  }
  if (!await confirm(_groupPlanChanges(changes)) || !active()) return null;
  if (journal.writes.isEmpty) return turnFor(const []);
  onStatus('Applying changes to PackReady…');
  return journal.apply(user, turnFor, snapshot.originals, active);
}

String _itemCount(int count) => '$count ${count == 1 ? 'item' : 'items'}';

String _checklistTitle(String activity) =>
    activity.toLowerCase().endsWith(' checklist')
        ? activity
        : '$activity checklist';

String _planDate(String iso) {
  final date = _isoDay(iso);
  return date == null ? iso : DateFormat.MMMd().format(date);
}

String _reviewWhen(DateTime value) {
  final local = value.toLocal();
  return local == _orchDay(local)
      ? DateFormat.yMMMd().format(local)
      : DateFormat('EEE, MMM d, y · h:mm a').format(local);
}

String _activityScope(PackingListsRecord record) {
  final data = record.snapshotData;
  final key = data['calendarEventKey'] as String? ?? '';
  final series = key.startsWith('series:') || key.contains(':series:');
  final rule = data['repeatRule'];
  final days = (data['calendarWeekdays'] as List? ??
          (rule is Map ? rule['weekdays'] as List? : null) ??
          const [])
      .whereType<int>()
      .where((d) => d >= 1 && d <= 7);
  final start = record.leaveDate?.toLocal();
  final end = calendarActivityEnd(record);
  final place = data['location'];
  final event = data['calendarEventTitle'];
  final provider = data['calendarSource'];
  final linked = key.isNotEmpty || data['calendarEventId'] != null;
  final skips = data['calendarExcludedDates'];
  final allDay = data['calendarAllDay'] == true ||
      (end == null && start != null && start == _orchDay(start));
  final stamp = DateFormat(allDay ? 'EEE, MMM d, y' : 'EEE, MMM d, y · h:mm a');
  return [
    if (series)
      'Recurring series list · ${days.isEmpty ? 'all linked days' : days.map((d) => _weekdays[d - 1]).join(', ')}'
    else if (data['repeatSeriesId'] != null)
      'One occurrence of a recurring activity${days.isEmpty ? '' : ' · ${days.map((d) => _weekdays[d - 1]).join(', ')}'}'
    else if (record.recurring)
      'Recurring tag · this list only'
    else
      'Single activity',
    if (start != null)
      '${series ? 'Anchor · ' : ''}${stamp.format(start)}'
          '${end != null && (!allDay || end.isAfter(_dayAfter(start))) ? ' – ${stamp.format(allDay ? _dayAfter(end, -1) : end)}' : ''}'
          '${allDay ? ' · All day' : ''}',
    if (place is String && place.trim().isNotEmpty) place.trim(),
    if (linked)
      [
        if (provider is String && provider.isNotEmpty) provider,
        if (event is String && event.isNotEmpty) event,
        'Calendar event${series ? 's' : ''} kept',
      ].join(' · '),
    if (series && skips is List && skips.isNotEmpty)
      'Already excluded · ${skips.join(', ')}',
  ].join('\n');
}

List<String> _itemDetails(List<PackItemStruct> items) => [
      for (final item in items)
        if (item.name.trim().isNotEmpty)
          [
            item.name,
            if (item.detail.trim().isNotEmpty) item.detail.trim(),
            if (item.category.trim().isNotEmpty) item.category.trim(),
            if (item.packed) 'Packed',
          ].join(' · '),
    ];

typedef _ItemDelta = ({List<String> add, List<String> remove});

_ItemDelta _itemDelta(List<PackItemStruct> before, List<PackItemStruct> after) {
  final oldNames = before.map((item) => item.name.trim().toLowerCase()).toSet();
  final newNames = after.map((item) => item.name.trim().toLowerCase()).toSet();
  return (
    add: [
      for (final item in after)
        if (!oldNames.contains(item.name.trim().toLowerCase())) item.name,
    ],
    remove: [
      for (final item in before)
        if (item.name.trim().isNotEmpty &&
            !newNames.contains(item.name.trim().toLowerCase()))
          item.name,
    ],
  );
}

List<String> _deltaDetails(_ItemDelta delta) => [
      for (final name in delta.add) '+ $name',
      for (final name in delta.remove) '− $name',
    ];

// Track original row indices while composing edits. Distinct rows may have
// the same name. Retain metadata on surviving and restored items.
class _ChecklistEdit {
  _ChecklistEdit(this.ref, this.seed, this.before, this.action);
  final DocumentReference ref;
  final Map<String, dynamic> seed, action;
  final List<PackItemStruct> before;
  final removed = <int>{};
  final added = <String, String>{};

  static String key(String value) => value.trim().toLowerCase();

  _ItemDelta get delta => (
        add: added.values.toList(),
        remove: [for (final i in removed) before[i].name],
      );

  List<Map<String, dynamic>> get rows => [
        for (final (i, row) in (seed['items'] as List? ?? const []).indexed)
          if (!removed.contains(i)) Map<String, dynamic>.from(row as Map),
        ...getPackItemListFirestoreData([
          for (final name in added.values)
            PackItemStruct(name: name, packed: false),
        ]),
      ];

  String? compose(
      Map<String, dynamic> step, String prompt, List<PackItemStruct> current) {
    final plus = (step['addItems'] as List? ?? const []).cast<String>();
    final minus = (step['removeItems'] as List? ?? const []).cast<String>();
    for (final name in minus) {
      final resolved = _intentItem(name, current);
      final target = key(resolved ?? name);
      if (plus.any((value) => key(value) == target)) {
        return 'Should I keep or remove “$name”?';
      }
      if (added.remove(target) != null) continue;
      final possible = [
        for (final (i, item) in before.indexed)
          if (!removed.contains(i) && key(item.name) == target) i,
      ];
      if (possible.length > 1) {
        final words = _intentWords(prompt);
        possible.removeWhere((i) => ![before[i].detail, before[i].category].any(
            (v) =>
                _intentWords(v).isNotEmpty &&
                words.containsAll(_intentWords(v))));
      }
      if (possible.length != 1) {
        return 'Which item on ${_docDisplayName(seed) ?? 'this list'} should I remove for “$name”?';
      }
      removed.add(possible.single);
    }
    for (final value in plus) {
      final name = value.trim();
      final folded = key(name);
      if (name.length > 72)
        return 'What shorter name should I use for “$name”?';
      if (current.any((item) => key(item.name) == folded)) continue;
      final prior =
          removed.where((i) => key(before[i].name) == folded).toList();
      if (prior.length > 1) return 'Which “$name” should I put back?';
      if (prior.isNotEmpty) {
        removed.remove(prior.single);
      } else {
        added[folded] = name;
      }
    }
    return null;
  }
}

ChecklistTemplatesRecord? _namedTemplate(
  Map<String, dynamic> action,
  String prompt,
  _OrchSnapshot snapshot,
  List<String> additions,
  List<String> removals,
) {
  // The deployed planner represents activity links as item edits. Identify the
  // named source only when the proposed item names also match that template.
  if (additions.isNotEmpty && removals.isNotEmpty) return null;
  final requested = [
    ...additions,
    ...removals,
  ].map((name) => name.toLowerCase());
  if (requested.isEmpty) return null;
  final candidates = _rankedTemplates(prompt, snapshot).where((template) {
    final names =
        template.items.map((item) => item.name.trim().toLowerCase()).toSet();
    return requested.every(names.contains);
  }).toList();
  return candidates.length == 1 ? candidates.single : null;
}

List<_PlanChange> _groupPlanChanges(List<_PlanChange> changes) {
  final groups = <Object, List<_PlanChange>>{};
  for (final change in changes) {
    final key = change.groupKey == null
        ? change
        : (
            change.groupKey,
            change.action,
            change.title,
            change.target,
            change.targetScope,
            change.isSkipped ? change.scope : null,
            jsonEncode(change.details.toList()..sort()),
          );
    groups.putIfAbsent(key, () => []).add(change);
  }
  return [
    for (final group in groups.values)
      if (group.length == 1)
        group.single
      else
        group.first.withOccurrences(
          [for (final change in group) ...change.occurrences]..sort(),
        ),
  ];
}

String _occurrenceLabel(List<DateTime> dates) {
  if (dates.isEmpty) return '';
  if (dates.length == 1) return _reviewWhen(dates.single);
  final first = dates.first;
  final last = dates.last;
  final format =
      first.year == last.year ? DateFormat.MMMd() : DateFormat.yMMMd();
  final start = format.format(first);
  final end = format.format(last);
  final range = start == end ? start : '$start – $end';
  return '${dates.length} occurrences · $range';
}

class _PlanChange {
  const _PlanChange(
    this.action,
    this.title,
    this.scope,
    this.details, {
    this.icon = 'edit',
    this.target,
    this.targetScope,
    this.occurrences = const [],
    this.groupKey,
  });

  final String action;
  final String title;
  final String scope;
  final List<String> details;
  final String icon;
  final String? target;
  final String? targetScope;
  final List<DateTime> occurrences;
  final String? groupKey;

  _PlanChange withOccurrences(List<DateTime> dates) => _PlanChange(
        action,
        title,
        scope,
        details,
        icon: icon,
        target: target,
        targetScope: targetScope,
        occurrences: dates,
      );

  bool get isAdd => action == 'Create' || action == 'Apply';
  bool get isDelete => action == 'Delete';
  bool get isUnlink => action == 'Unlink';
  bool get isSkipped => action == 'Already linked';
}

// Calendar rules use local wall time and an inclusive date range.
const _weekdays = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];
// Read wall clocks only when a structured schedule is unavailable.
List<int> _wallClocks(String text) {
  final s = text.toLowerCase().replaceAllMapped(
      RegExp(r'([ap])\.m\.?', caseSensitive: false), (m) => '${m[1]}m');
  final matches = RegExp(r'\b(?:(half past|quarter past|quarter to)\s+)?'
          r'(noon|midnight|one|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve|\d{1,2})'
          r'(?::([0-5]\d))?(?:\s*(am|pm|in the morning|in the afternoon|in the evening|at night))?\b')
      .allMatches(s);
  final result = <int>[];
  for (final m in matches) {
    final word = m[2]!;
    final suffix = m[4];
    final before = s.substring(0, m.start);
    final after = s.substring(m.end);
    if (word == 'noon' || word == 'midnight') {
      result.add(word == 'noon' ? 720 : 0);
      continue;
    }
    if (suffix == null && m[3] == null && m[1] == null) {
      if (!RegExp(r'\b(?:at|from)\s*$').hasMatch(before) ||
          !RegExp(r'^\s*(?:to|until|[-–])\s*\d{1,2}(?::\d\d)?\s*[ap]m\b')
              .hasMatch(after)) continue;
    }
    var h = int.tryParse(word) ??
        'one two three four five six seven eight nine ten eleven twelve'
                .split(' ')
                .indexOf(word) +
            1;
    if (suffix != null) {
      if (h < 1 || h > 12) return [-1];
      h = h % 12 + (suffix == 'am' || suffix.endsWith('morning') ? 0 : 12);
    } else if (h > 23 || m[1] != null) {
      return [-1];
    } else if (m[3] == null && h < 12 && after.contains('pm')) {
      final end =
          int.tryParse(RegExp(r'\d+').firstMatch(after)?.group(0) ?? '');
      if (end != null && h < end) h += 12;
    }
    result.add((h * 60 +
            (int.tryParse(m[3] ?? '') ?? 0) +
            switch (m[1]) {
              'half past' => 30,
              'quarter past' => 15,
              'quarter to' => -15,
              _ => 0
            }) %
        1440);
  }
  return result;
}

String _wallTime(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';

const _dayPattern =
    r'mon(?:day)?|tue(?:sday)?|wed(?:nesday)?|thu(?:rsday)?|fri(?:day)?|sat(?:urday)?|sun(?:day)?';
int _weekdayNumber(String text) =>
    1 +
    _weekdays.indexWhere((day) =>
        day.toLowerCase().startsWith(text.substring(0, 3).toLowerCase()));

List<DateTime> _calendarDays(String input, DateTime today) {
  final days = <DateTime>{};
  final s = input.toLowerCase();
  const months = 'jan feb mar apr may jun jul aug sep oct nov dec';
  final pattern = RegExp(
      r'\b(\d{4}-\d\d-\d\d|day after tomorrow|tomorrow|today|tonight|yesterday|'
      r'(jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)[a-z]*\.?\s+(\d{1,2})(?:st|nd|rd|th)?(?:,?\s+(\d{4}))?|'
      '(?:this |next )?($_dayPattern))\\b');
  for (final m in pattern.allMatches(s)) {
    final word = m[1]!;
    if (m[2] != null) {
      final month = months.split(' ').indexOf(m[2]!) + 1;
      final d = int.parse(m[3]!);
      var year = int.tryParse(m[4] ?? '') ?? today.year;
      if (m[4] == null && DateTime(year, month, d).isBefore(today)) year++;
      final date = DateTime(year, month, d);
      if (date.month == month) days.add(date);
      var rest = s.substring(m.end);
      final next = RegExp(
          r'^\s*(?:,\s*(?:and\s+)?|and\s+)(\d{1,2})(?:st|nd|rd|th)?\b(?!:|\s*(?:am|pm)\b)');
      for (var extra = next.firstMatch(rest);
          extra != null;
          extra = next.firstMatch(rest)) {
        final other = DateTime(year, month, int.parse(extra[1]!));
        if (other.month == month) days.add(other);
        rest = rest.substring(extra.end);
      }
    } else if (m[5] != null) {
      if (RegExp(
              r'^\s*,?\s*(jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)[a-z]*\s+\d')
          .hasMatch(s.substring(m.end))) continue;
      final distance = (_weekdayNumber(m[5]!) - today.weekday) % 7;
      days.add(_dayAfter(
          today, distance == 0 && word.startsWith('next') ? 7 : distance));
    } else if (_isoDay(word) case final date?) {
      days.add(date);
    } else if (!word.contains('-')) {
      days.add(_dayAfter(
          today,
          word == 'today' || word == 'tonight'
              ? 0
              : word == 'yesterday'
                  ? -1
                  : word == 'tomorrow'
                      ? 1
                      : 2));
    }
  }
  return days.toList();
}

bool _linkedSeries(Map data) {
  final key = data['calendarEventKey'];
  return key is String &&
      (key.startsWith('series:') || key.contains(':series:'));
}

List<PackReadyCalendarEventStruct> _seriesEvents(
        _OrchSnapshot snapshot, Map<String, dynamic> data) =>
    snapshot.rawEvents
        .where((e) => e.seriesId.isNotEmpty && _matchesCalendarLink(e, data))
        .toList()
      ..sort((a, b) => _orchEventStart(a)!.compareTo(_orchEventStart(b)!));

void _reanchor(_OrchSnapshot snapshot, PackingListsRecord record,
    Map<String, dynamic> update) {
  final old = record.leaveDate?.toLocal();
  final after = {...record.snapshotData, ...update};
  if (old != null && calendarAllowsOccurrence(after, old)) return;
  final next = _seriesEvents(snapshot, after)
      .where((e) => !_orchEventStart(e)!.isBefore(snapshot.today))
      .firstOrNull;
  if (next == null)
    return; // d7aa suppresses skipped automatic dues in the journal.
  final event = _orchEventStart(next)!;
  final date = calendarPackingStart(after, event);
  final end = _orchEventEnd(next, event);
  final shifted = after['calendarPackingMinute'] is int;
  update.addAll({
    'leaveDate': date,
    'endTime': shifted
        ? date.add(next.allDay || end == null
            ? const Duration(hours: 1)
            : end.difference(event))
        : end,
    'calendarEventId': next.id,
    'calendarAllDay': !shifted && next.allDay
  });
}

DateTime? _localInstant(dynamic v) => v is Timestamp
    ? v.toDate().toLocal()
    : v is DateTime
        ? v.toLocal()
        : null;

Map<String, dynamic>? _moveFields(PackingListsRecord record,
    Map<String, dynamic> action, DateTime? original, DateTime? end) {
  final day = _isoDay(action['date']) ?? original;
  if (day == null || action['date'] != null && _isoDay(action['date']) == null)
    return null;
  final clock = _clockMinutes(action['startTime']);
  final until = _clockMinutes(action['endTime']);
  if (action['startTime'] != null && clock == null ||
      action['endTime'] != null && until == null ||
      clock == null && action['date'] == null) return null;
  final prior = record.snapshotData;
  final allDay = clock == null &&
      (prior['calendarAllDay'] == true ||
          end == null && (original == null || original == _orchDay(original)));
  final minutes =
      clock ?? (original == null ? 0 : original.hour * 60 + original.minute);
  if (until == minutes) return null;
  final first = _orchDay(day);
  final window = _activityWindow(first, first, allDay ? null : minutes, until);
  if (!allDay && window.start.hour * 60 + window.start.minute != minutes)
    return null;
  var ending = window.end;
  if (until == null &&
      original != null &&
      end != null &&
      end.isAfter(original)) {
    if (allDay) {
      ending = _dayAfter(
          first,
          DateTime.utc(end.year, end.month, end.day)
              .difference(
                  DateTime.utc(original.year, original.month, original.day))
              .inDays);
    } else if (prior['calendarAllDay'] != true) {
      ending = window.start.add(end.difference(original));
    }
  }
  final base = prior['repeatRule'];
  return {
    'leaveDate': window.start,
    'endTime': ending,
    'calendarAllDay': allDay,
    if (prior['repeatSeriesId'] != null)
      'repeatOriginalDate': prior['repeatOriginalDate'] ??
          (original == null ? null : _ymd(original)),
    if (base is Map && action['adjustRule'] == true)
      'repeatRule': {
        ...base,
        'startTime': _wallTime(minutes),
        'endTime': _wallTime(ending.hour * 60 + ending.minute)
      },
  };
}

// Expand client-owned scope only after the server's handles have been checked.
List<Map<String, dynamic>> _calendarActions(
    _OrchSnapshot snapshot, String prompt, List<Map<String, dynamic>> input) {
  final actions = [for (final a in input) Map<String, dynamic>.of(a)];
  final today = snapshot.today;
  final text = prompt.toLowerCase();
  final move = RegExp(
          r'\b(?:move|reschedule|shift|postpone|push back|change (?:the )?time)\b')
      .firstMatch(text);
  final docs = snapshot.activitiesById;
  if (move != null &&
      _requestClauses(text).length == 1 &&
      !actions.any((a) =>
          a['type'] == 'reschedule_activity' || a['type'] == 'set_reminder')) {
    final candidates = <String>{
      for (final a in actions)
        if (a['type'] == 'delete_activities')
          ...(a['activityIds'] as List).whereType<String>()
        else if (a['activityId'] case final String id)
          id,
    };
    final creates =
        actions.where((a) => a['type'] == 'draft_activity').toList();
    if (candidates.length == 1 && creates.length <= 1) {
      final id = candidates.single;
      final create = creates.firstOrNull;
      final schedule = create?['schedule'];
      final source = actions
          .where((a) =>
              a['type'] == 'exclude_calendar_dates' ||
              a['type'] == 'delete_activities')
          .firstOrNull;
      final clocks = _wallClocks(text.substring(move.end));
      if (create != null && source != null) {
        if (create != null) actions.remove(create);
        if (source != null) actions.remove(source);
        actions.add({
          'type': 'reschedule_activity',
          'activityId': id,
          '_scope': source['_scope'],
          if (source?['dates'] != null) 'dates': source!['dates'],
          if (create?['date'] != null) 'date': create!['date'],
          if (schedule is Map) ...{
            'startTime': schedule['startTime'],
            'endTime': schedule['endTime']
          } else if (clocks.length == 1)
            'startTime': _wallTime(clocks.single),
          if (source?['stepId'] != null) 'stepId': source!['stepId'],
        });
      }
    }
  }
  final out = <Map<String, dynamic>>[];
  for (final a in actions) {
    final type = a['type'];
    final before = out.length;
    if (type == 'draft_calendar_events' && actions.length == 1)
      a['_request'] = prompt;
    if (type == 'delete_activities' && a['_verifiedIds'] == true) {
      out.add(a);
      continue;
    }
    final deleting = type == 'delete_activities';
    final skipping = type == 'exclude_calendar_dates';
    final moving = type == 'reschedule_activity';
    if (!deleting &&
        !skipping &&
        !moving &&
        type != 'edit_activity_items' &&
        type != 'set_reminder') {
      out.add(a);
      continue;
    }
    final ids = deleting
        ? (a['activityIds'] as List).cast<String>()
        : [a['activityId'] as String];
    final selected = <String>{};
    for (final id in ids) {
      final doc = docs[id];
      if (doc == null)
        throw const FormatException('Which activity did you mean?');
      final data = doc.snapshotData;
      final link = _linkedSeries(data);
      final seriesId = data['repeatSeriesId'];
      final family = seriesId is String && seriesId.isNotEmpty;
      final scope = a['_scope'] as _RequestScope;
      final scopedText = scope.text;
      final text = scopedText;
      final days = scope.days;
      final singleOnly = a['scope'] == 'single' || a['scope'] == 'dates';
      final isFuture = scope.future && !singleOnly;
      final explicitFrom = _isoDay(a['effectiveFrom']);
      if (a['effectiveFrom'] != null &&
          (explicitFrom == null ||
              !isFuture ||
              scope.days.isNotEmpty && !scope.days.contains(explicitFrom))) {
        throw const FormatException(
            'Which date should the future changes start?');
      }
      final boundary =
          explicitFrom != null && explicitFrom.isAfter(scope.from ?? today)
              ? explicitFrom
              : scope.from ?? today;
      final scopeDays = <String>{...(a['dates'] as List? ?? []).cast<String>()};
      if (scopeDays.any(scope.protected.contains)) {
        scopeDays.removeAll(scope.protected);
        if (scopeDays.isEmpty)
          throw const FormatException('Which dates may I change?');
      }
      final dated = days.isNotEmpty && !isFuture && scope.until == null;
      final all = scope.whole &&
          !dated &&
          !isFuture &&
          scopeDays.isEmpty &&
          a['scope'] != 'single' &&
          a['scope'] != 'dates' &&
          scope.until == null;
      if (dated &&
          (deleting ||
              skipping ||
              type == 'edit_activity_items' ||
              moving && (days.length > 1 || a['date'] == null))) {
        final asked = (moving ? days.take(1) : days).map(_ymd).toSet();
        if (scopeDays.isEmpty) {
          scopeDays.addAll(asked);
        } else if (!asked.containsAll(scopeDays)) {
          throw const FormatException(
              'The requested dates do not match the selected occurrences. Which should change?');
        }
      }
      if (deleting &&
          scopeDays.isEmpty &&
          !scope.bounded &&
          (family || link) &&
          RegExp(r'\b(?:only|just|single|occurrence|instance|one date|this date|next)\b')
              .hasMatch(scopedText) &&
          !all &&
          !isFuture) {
        final chosen = snapshot.focus['selectedActivityId'];
        final day = _isoDay(snapshot.focus['selectedDate']);
        if (chosen != id || day == null)
          throw const FormatException(
              'Which date of this series should I remove?');
        scopeDays.add(_ymd(day));
      }
      if (scope.bounded &&
          !link &&
          (scope.until != null || scope.protected.isNotEmpty) &&
          (!family || scopeDays.isEmpty && !all && !isFuture)) {
        final date = doc.leaveDate?.toLocal();
        if (date == null || !scope.allows(date)) {
          throw const FormatException(
              'The proposed activity is outside the eligible dates. Which dates should change?');
        }
      }
      if (scope.until != null && scopeDays.isNotEmpty) {
        if (scopeDays.any((day) => !scope.allows(_isoDay(day)!))) {
          throw const FormatException(
              'Which dates within the requested range should change?');
        }
      }

      // A finite date list takes precedence over a plural weekday description.
      final weekdayRule = (deleting || skipping) &&
          !scope.bounded &&
          !RegExp(r'\bfor\s+(?:the\s+)?(?:\d+|one|two|three|four|five|six|a week|a month)\b|\b(?:until|through|between|except|these|those|only|next|this|keep|leave)\b')
              .hasMatch(text) &&
          (RegExp('\\b(?:every|all|each)\\s+(?:$_dayPattern)s?\\b')
                  .hasMatch(text) ||
              days.isEmpty && RegExp('\\b(?:$_dayPattern)s\\b').hasMatch(text));
      final omit = <int>{
        if (weekdayRule)
          for (final m in RegExp('\\b($_dayPattern)s?\\b').allMatches(text))
            _weekdayNumber(m[1]!),
      };
      if (omit.isNotEmpty) scopeDays.clear();
      if (skipping && scopeDays.isEmpty && omit.isEmpty) {
        throw const FormatException('Which dates should I skip?');
      }
      if (link) {
        if (scope.bounded && scopeDays.isEmpty) {
          throw const FormatException(
              'Which individual calendar dates should change? Other dates will stay linked.');
        }
        if (scopeDays.isNotEmpty &&
            (deleting || skipping || type == 'edit_activity_items')) {
          final events = _seriesEvents(snapshot, data);
          final clocks = _wallClocks(scopedText);
          for (final day in scopeDays) {
            final times = events
                .map((e) => _orchEventStart(e)!)
                .where((t) => _ymd(t) == day)
                .toList();
            if (times.isEmpty &&
                (data['calendarExcludedDates'] as List? ?? []).contains(day))
              continue;
            if (times.isEmpty ||
                clocks.isNotEmpty &&
                    (clocks.length != 1 ||
                        !times.any(
                            (t) => t.hour * 60 + t.minute == clocks.single))) {
              throw FormatException(
                  'No matching calendar time on $day. Which occurrence should change?');
            }
            if (times.length > 1 && (clocks.isNotEmpty || !scope.dayWide)) {
              throw FormatException(
                  'Several events share $day. This linked list can only skip the whole date. Should I skip all times?');
            }
          }
        }
        if (type == 'set_reminder' &&
            scope.days.isNotEmpty &&
            (doc.leaveDate == null ||
                !scope.days
                    .map(_ymd)
                    .contains(_ymd(doc.leaveDate!.toLocal())))) {
          throw const FormatException(
              'This list has one shared reminder. Which upcoming departure should it use?');
        }

        if (skipping ||
            deleting && (isFuture || omit.isNotEmpty || scopeDays.isNotEmpty)) {
          out.add({
            ...a,
            'type': 'exclude_calendar_dates',
            'activityId': id,
            'dates': scopeDays.toList(),
            if (omit.isNotEmpty || isFuture && deleting) ...{
              'stopWeekdays':
                  omit.isEmpty ? [1, 2, 3, 4, 5, 6, 7] : omit.toList(),
              'effectiveFrom': _ymd(boundary),
            }
          });
        } else if (deleting) {
          selected.add(id);
          if (all) {
            for (final child in docs.values) {
              if (child.snapshotData['calendarParentId'] == id)
                selected.add(child.reference.id);
            }
          }
        } else {
          if (moving && all && !isFuture && scopeDays.isEmpty) {
            throw const FormatException(
                'This list follows provider times. Which day should move to a separate Stow date?');
          }
          out.add({
            ...a,
            if (type == 'edit_activity_items' &&
                (scopeDays.isNotEmpty || isFuture)) ...{
              'type': 'reschedule_activity',
              'occurrenceItems': true,
            },
            if (scopeDays.isNotEmpty) 'dates': scopeDays.toList(),
            if (isFuture) 'effectiveFrom': _ymd(boundary)
          });
        }
        continue;
      }
      final date = doc.leaveDate?.toLocal();
      final members = <PackingListsRecord>[];
      if ((all || isFuture) &&
          !family &&
          doc.recurring &&
          data['calendarSource'] == packReadyCalendarSource &&
          ids.length == 1 &&
          deleting &&
          docs.values.any((r) =>
              r.reference.id != id &&
              r.tripName == doc.tripName &&
              r.recurring)) {
        throw const FormatException(
            'These dates have no saved series identity. Which dates should I remove?');
      }
      if (family &&
          deleting &&
          ids.length == 1 &&
          !all &&
          !isFuture &&
          scopeDays.isEmpty &&
          omit.isEmpty &&
          RegExp(r'\b(series|recurring|repeating|routine)\b')
              .hasMatch(scopedText)) {
        throw const FormatException(
            'Which date should I remove, or do you mean the entire series?');
      }
      if (family &&
          scope.until == null &&
          (all ||
              isFuture ||
              skipping ||
              omit.isNotEmpty ||
              scopeDays.isNotEmpty)) {
        members.addAll(docs.values
            .where((r) => r.snapshotData['repeatSeriesId'] == seriesId));
      } else if (skipping &&
          scopeDays.length > 1 &&
          doc.recurring &&
          data['calendarSource'] == packReadyCalendarSource &&
          date != null) {
        // For legacy rows resolve only the exact requested days. Never invent a family.
        for (final day in scopeDays) {
          final same = docs.values.where((r) {
            final t = r.leaveDate?.toLocal();
            return r.recurring &&
                r.tripName == doc.tripName &&
                r.activity == doc.activity &&
                r.snapshotData['location'] == data['location'] &&
                r.snapshotData['calendarSource'] == packReadyCalendarSource &&
                r.snapshotData['repeatSeriesId'] == null &&
                t != null &&
                _ymd(t) == day &&
                t.hour == date.hour &&
                t.minute == date.minute;
          }).toList();
          if (same.length != 1)
            throw FormatException('Which activity on $day should I skip?');
          members.add(same.single);
        }
      } else {
        members.add(doc);
      }
      if (moving &&
          members.length > 1 &&
          scopeDays.length != 1 &&
          a['date'] != null &&
          !(isFuture && a['startTime'] != null)) {
        throw const FormatException(
            'Which occurrence should move to the new date?');
      }
      // A dated delete can arrive here as an exclusion. A moved sibling may
      // share this date, so never expand a single match by day alone.
      final finiteRemoval =
          (skipping || deleting || type == 'edit_activity_items') &&
              scopeDays.isNotEmpty;
      final clocks = finiteRemoval ? _wallClocks(scopedText) : const <int>[];
      if (clocks.length > 1 || clocks.contains(-1)) {
        throw const FormatException('Which time should I remove on each date?');
      }
      final chosen =
          finiteRemoval && family && scopeDays.length == 1 && clocks.isEmpty
              ? docs[a['_selection'] ??
                  snapshot.focus['resolvedActivityId'] ??
                  _intentTarget(scopedText, snapshot)]
              : null;
      final selectedDay = chosen?.leaveDate?.toLocal();
      final bound = selectedDay != null &&
          scopeDays.contains(_ymd(selectedDay)) &&
          chosen?.snapshotData['repeatSeriesId'] == seriesId;
      final found = <String>{};
      for (final member in members) {
        final d = member.leaveDate?.toLocal();
        if (scope.bounded && (d == null || !scope.allows(d))) continue;
        if (isFuture && (d == null || d.isBefore(boundary))) continue;
        if (omit.isNotEmpty &&
            (d == null || d.isBefore(boundary) || !omit.contains(d.weekday)))
          continue;
        if (scopeDays.isNotEmpty && (d == null || !scopeDays.contains(_ymd(d))))
          continue;
        if (finiteRemoval && d != null) {
          if (clocks.isNotEmpty && d.hour * 60 + d.minute != clocks.single)
            continue;
          if (!scope.dayWide &&
              bound &&
              member.reference.id != chosen!.reference.id) continue;
          if (!scope.dayWide && found.contains(_ymd(d))) {
            throw FormatException(
                'More than one occurrence matches ${_ymd(d)}. Which time should I remove?');
          }
        }
        if (d != null) found.add(_ymd(d));
        if (skipping || deleting) {
          selected.add(member.reference.id);
        } else {
          out.add({
            ...a,
            'activityId': member.reference.id,
            if (moving && family && (all || isFuture) && scopeDays.isEmpty) ...{
              'adjustRule': true,
              'date': null
            }
          });
        }
      }
      if (finiteRemoval &&
          !scope.dayWide &&
          scopeDays.length == 1 &&
          selected.length > 1) {
        throw const FormatException(
            'Which activity on that date should I remove?');
      }
      if ((moving || type == 'set_reminder') &&
          scopeDays.length == 1 &&
          out.length - before > 1) {
        throw const FormatException('Which list at that time should I move?');
      }
      if (ids.length == 1 && !found.containsAll(scopeDays)) {
        throw const FormatException('Which scheduled occurrence did you mean?');
      }
    }
    if (selected.isNotEmpty) {
      out.add({
        ...a,
        'type': 'delete_activities',
        'activityIds': selected.toList()
      });
    } else if (before == out.length) {
      throw const FormatException('Which scheduled activity should I change?');
    }
  }
  // Compose repeated exclusions as one update. Keep separate later edits in order.
  for (var i = out.length - 1; i > 0; i--) {
    final next = out[i], prev = out[i - 1];
    if (next['type'] == 'exclude_calendar_dates' &&
        prev['type'] == next['type'] &&
        prev['activityId'] == next['activityId'] &&
        prev['stopWeekdays'] == null &&
        next['stopWeekdays'] == null) {
      prev['dates'] = <String>{
        ...(prev['dates'] as List).cast<String>(),
        ...(next['dates'] as List).cast<String>()
      }.toList();
      out.removeAt(i);
    }
  }
  for (final base in out.where((a) =>
      a['type'] == 'draft_calendar_events' &&
      a['scope'] != 'dates' &&
      (a['seriesId'] ?? '') != '')) {
    final overrides = out.where((a) =>
        a['type'] == 'draft_calendar_events' &&
        a['scope'] == 'dates' &&
        a['provider'] == base['provider'] &&
        a['calendarId'] == base['calendarId'] &&
        a['seriesId'] == base['seriesId']);
    if (overrides.isNotEmpty) {
      base['excludedDates'] = <String>{
        ...(base['excludedDates'] as List? ?? []).cast<String>(),
        for (final a in overrides) ...(a['dates'] as List).cast<String>()
      }.toList();
    }
  }
  return out;
}

String _ymd(DateTime day) => day.toIso8601String().split('T').first;
DateTime _dayAfter(DateTime date, [int delta = 1]) =>
    DateTime(date.year, date.month, date.day + delta);

DateTime? _isoDay(Object? value) {
  if (value is! String || !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value))
    return null;
  final date = DateTime.tryParse(value);
  return date != null && _ymd(date) == value ? date : null;
}

int? _clockMinutes(Object? value) {
  if (value is! String ||
      !RegExp(r'^(?:[01]\d|2[0-3]):[0-5]\d$').hasMatch(value)) return null;
  return int.parse(value.substring(0, 2)) * 60 + int.parse(value.substring(3));
}

typedef _ActivityWindow = ({DateTime start, DateTime end, bool allDay});

_ActivityWindow _activityWindow(
  DateTime first,
  DateTime last,
  int? startClock,
  int? endClock,
) {
  if (startClock == null) {
    return (start: first, end: _dayAfter(last), allDay: true);
  }
  DateTime at(DateTime day, int minutes) {
    final t =
        DateTime(day.year, day.month, day.day, minutes ~/ 60, minutes % 60);
    if (t.hour * 60 + t.minute != minutes || _ymd(t) != _ymd(day)) {
      throw FirebaseFunctionsException(
          code: 'invalid-argument',
          message: 'That time does not exist on ' +
              _ymd(day) +
              ' in local time (' +
              t.timeZoneName +
              '). Choose another time.');
    }
    return t;
  }

  final start = at(first, startClock);
  final end = endClock == null
      ? (last == first ? start.add(const Duration(hours: 1)) : _dayAfter(last))
      : at(last == first && endClock < startClock ? _dayAfter(last) : last,
          endClock);
  return (start: start, end: end, allDay: false);
}

String _activityWhen(_ActivityWindow window, {required bool repeat}) {
  final format = DateFormat.yMMMd();
  final start = window.start;
  final end = window.allDay ? _dayAfter(window.end, -1) : window.end;
  final sameDay = _orchDay(start) == _orchDay(end);
  final fromDay = format.format(start);
  final toDay = format.format(end);
  final clock = DateFormat.jm();
  if (window.allDay) {
    if (repeat) return 'All day';
    return sameDay ? '$fromDay · All day' : '$fromDay – $toDay · All day';
  }
  final fromTime = clock.format(start) + ' ' + start.timeZoneName;
  final toTime = clock.format(end) + ' ' + end.timeZoneName;
  if (repeat) return '$fromTime – $toTime${sameDay ? '' : ' next day'}';
  return sameDay
      ? '$fromDay · $fromTime – $toTime'
      : '$fromDay $fromTime – $toDay $toTime';
}

class _RepeatRule {
  _RepeatRule(
    this.weekdays,
    this.start,
    this.end,
    this.startTime,
    this.endTime,
    this.excludeHolidays,
  );
  final List<int> weekdays;
  final DateTime start, end;
  final int? startTime, endTime;
  final bool excludeHolidays;

  static _RepeatRule? fromJson(Object? input) {
    if (input is! Map ||
        input['weekdays'] is! List ||
        (input['weekdays'] as List).any((v) => v is! int) ||
        input['excludeHolidays'] is! bool) return null;
    final days = (input['weekdays'] as List).whereType<int>().toSet().toList()
      ..sort();
    final start = _isoDay(input['startDate']);
    final end = _isoDay(input['endDate']);
    final from = _clockMinutes(input['startTime']);
    final to = _clockMinutes(input['endTime']);
    if (days.isEmpty ||
        days.first < 1 ||
        days.last > 7 ||
        start == null ||
        end == null ||
        (input['startTime'] != null && from == null) ||
        (input['endTime'] != null && to == null) ||
        (to != null && (from == null || from == to)) ||
        end.isBefore(start) ||
        !end.isBefore(_dayAfter(start, 366))) return null;
    return _RepeatRule(
      days,
      start,
      end,
      from,
      to,
      input['excludeHolidays'] as bool,
    );
  }

  _ActivityWindow windowOn(DateTime day) =>
      _activityWindow(day, day, startTime, endTime);

  Iterable<DateTime> expand() sync* {
    final holidays = excludeHolidays
        ? {
            for (var year = start.year - 1; year <= end.year + 1; year++)
              ..._federalHolidays(year),
          }
        : <DateTime, String>{};
    for (var day = start; !day.isAfter(end); day = _dayAfter(day)) {
      if (weekdays.contains(day.weekday) && !holidays.containsKey(day)) {
        yield day;
      }
    }
  }
}

Map<DateTime, String> _federalHolidays(int year) {
  DateTime nth(int month, int weekday, int week) {
    final first = DateTime(year, month);
    return _dayAfter(first, (weekday - first.weekday) % 7 + 7 * (week - 1));
  }

  final mayEnd = DateTime(year, 6, 0);
  final dates = <DateTime, String>{
    DateTime(year, 1, 1): 'New Year’s Day',
    nth(1, DateTime.monday, 3): 'Martin Luther King Jr. Day',
    nth(2, DateTime.monday, 3): 'Washington’s Birthday',
    _dayAfter(mayEnd, -((mayEnd.weekday - DateTime.monday) % 7)):
        'Memorial Day',
    if (year >= 2021) DateTime(year, 6, 19): 'Juneteenth',
    DateTime(year, 7, 4): 'Independence Day',
    nth(9, DateTime.monday, 1): 'Labor Day',
    nth(10, DateTime.monday, 2): 'Columbus Day',
    DateTime(year, 11, 11): 'Veterans Day',
    nth(11, DateTime.thursday, 4): 'Thanksgiving Day',
    DateTime(year, 12, 25): 'Christmas Day',
  };
  return {
    ...dates,
    for (final entry in dates.entries)
      if (entry.key.weekday == DateTime.saturday ||
          entry.key.weekday == DateTime.sunday)
        _dayAfter(entry.key, entry.key.weekday == DateTime.saturday ? -1 : 1):
            '${entry.value} (observed)',
  };
}

// A reminder is a patch to an existing list. Queue only after the journal commits.
int? _reminderOffset(String text) {
  final m = RegExp(
          r'\b(a|an|one|two|three|four|half an?|\d+)\s*(minutes?|mins?|hours?|hrs?|days?)\s*(before|prior|ahead|earlier|later|in advance)\b')
      .firstMatch(text);
  if (m == null) return null;
  final amount = switch (m[1]) {
    'a' || 'an' || 'one' => 1,
    'two' => 2,
    'three' => 3,
    'four' => 4,
    'half an' || 'half a' => 0.5,
    _ => int.tryParse(m[1]!) ?? 0,
  };
  final scale = m[2]!.startsWith('h')
      ? 60
      : m[2]!.startsWith('d')
          ? 1440
          : 1;
  final minutes = (amount * scale).round();
  return minutes > 0 && minutes <= 525600 ? minutes : null;
}

String? _reminderStep(
    String prompt,
    Map<String, dynamic> step,
    _OrchSnapshot snapshot,
    void Function(DocumentReference,
            Map<String, dynamic> Function(Map<String, dynamic>), _PlanChange)
        update,
    List<_OrchResultLine> lines) {
  final record = snapshot.activitiesById[step['activityId']];
  if (record == null) return 'Which activity should I use for the reminder?';
  final text = prompt.toLowerCase();
  final data = record.snapshotData;
  final start = record.leaveDate?.toLocal();
  final previous = _localInstant(data['reminderTime']);
  final lead = data['reminderLeadMinutes'];
  final remove = step['remove'] == true ||
      RegExp(r'\b(remove|delete|clear|cancel|turn off|disable)\s+(?:the |my |that |this )?(?:\w+ ){0,3}(?:reminders?|alerts?)\b')
          .hasMatch(text);
  String label(DateTime t) =>
      DateFormat('EEE, MMM d, y · h:mm a').format(t.toLocal());
  final patch = <String, dynamic>{};
  String change;
  if (remove) {
    if (previous == null && lead is! int)
      return 'There is no reminder to remove for ' + record.tripName + '.';
    patch.addAll({
      'reminderTime': null,
      'reminderLeadMinutes': null,
      'reminderNote': null
    });
    change = 'Remove reminder';
  } else {
    DateTime? target;
    int? nextLead;
    final offset = step['leadMinutes'] ?? _reminderOffset(text);
    if (step['due'] is String) {
      target = DateTime.tryParse(step['due'])?.toLocal();
    } else if (offset is int && offset > 0 && offset <= 525600) {
      final shift = RegExp(r'\b(earlier|later)\b').firstMatch(text);
      final base = shift != null && previous != null ? previous : start;
      if (base == null)
        return 'What date and time should I use for the reminder?';
      target =
          base.add(Duration(minutes: shift?[1] == 'later' ? offset : -offset));
      if (start != null && (shift == null || previous == null || lead is int)) {
        final delta = start.difference(target);
        if (delta.inMinutes > 0 && delta == Duration(minutes: delta.inMinutes))
          nextLead = delta.inMinutes;
      }
    } else {
      final day = _intentDate(text, snapshot.today) ?? previous ?? start;
      final clock = _clockMinutes(_intentClock(text));
      if (day != null && clock != null) {
        target =
            DateTime(day.year, day.month, day.day, clock ~/ 60, clock % 60);
        if (target.hour * 60 + target.minute != clock)
          return 'That local time is unavailable. What time should I use?';
      }
    }
    if (target == null)
      return 'How long before the activity, or at what time, should I remind you?';
    if (!target.isAfter(DateTime.now()))
      return 'Which future time should I use for the reminder?';
    if (nextLead != null && skippedReminderDeparture(record))
      return 'That occurrence was skipped. Which date should I use?';
    if (previous?.isAtSameMomentAs(target) == true)
      return 'The reminder already matches that time.';
    patch.addAll({
      'reminderTime': target,
      'reminderLeadMinutes': nextLead,
      if (!data.containsKey('reminderQueuedMs')) 'reminderQueuedMs': <int>[]
    });
    change = 'Remind at ' + label(target);
  }
  final details = [
    if (previous != null) 'Previous reminder · ' + label(previous),
    change,
    if (previous?.isAfter(DateTime.now()) == true ||
        reminderReceipts(data).isNotEmpty)
      reminderStale
  ];
  update(
      record.reference,
      (_) => patch,
      _PlanChange('Update', record.tripName,
          'Reminder · ' + _activityScope(record), details));
  lines.add(_OrchResultLine('edit', record.tripName + ' · ' + change));
  return null;
}

// Older callable versions can silently drop a clause or cap an item/target array.
// Recover only explicit values from this request and the authorized snapshot.
String? _completeRequests(
    String prompt, _OrchSnapshot snapshot, List<Map<String, dynamic>> steps) {
  if (steps.isEmpty) return null;
  final text = prompt.toLowerCase();
  bool has(String type) => steps.any((s) => s['type'] == type);
  final clauses = _requestClauses(text);
  // Never approve just the other steps when a reminder instruction didn't bind.
  final requestedReminders = clauses
      .where((clause) =>
          _reminderClause(clause) ||
          RegExp(r'\b(?:remind|alert|notify)\s+me\b').hasMatch(clause))
      .length;
  if (steps.where((s) => s['type'] == 'set_reminder').length <
      requestedReminders) {
    return 'Which activity and time should I use for the reminder? Nothing was applied.';
  }
  if (has('delete_activities') || has('delete_templates')) {
    if (clauses.length > steps.length)
      return 'I could not match every part of this request. Which change goes with the deletion?';
    if (steps.length == 1 &&
        !RegExp(r'\b(?:all|both|each|every|whole|entire|series|and|these|those|them|activities|templates|lists)\b')
            .hasMatch(text)) {
      final ids = steps.single['activityIds'] ?? steps.single['templateIds'];
      if (ids is List && ids.length > 1)
        return 'Which single list should I remove?';
    }
  }
  if (steps.length == 1 &&
      const {'edit_activity_items', 'edit_template_items'}
          .contains(steps.single['type'])) {
    final step = steps.single;
    final count = RegExp(r'\b(\d+)\s+items?\b[^:]*:\s*(.+)$',
            caseSensitive: false, dotAll: true)
        .firstMatch(prompt);
    if (count != null) {
      final names = count[2]!
          .split(RegExp(r'[,;\n]+'))
          .map((x) => x.trim())
          .where((x) => x.isNotEmpty)
          .toList();
      final field = RegExp(r'\b(?:add|include|put|pack)\b').hasMatch(text)
          ? 'addItems'
          : 'removeItems';
      final supplied = step[field];
      if (supplied is! List ||
          supplied.isEmpty ||
          int.tryParse(count[1]!) != names.length ||
          names.any((x) => x.length > 72) ||
          supplied.length > names.length ||
          supplied.indexed.any((e) =>
              e.$2.toString().toLowerCase() != names[e.$1].toLowerCase())) {
        return 'Which exact items should I change? I could not match the whole list.';
      }
      step[field] = names;
    }
  }
  // Uniform explicit bulk edits can cover more rows than the planner's step limit.
  if (steps.every((s) => s['type'] == 'edit_activity_items') &&
      RegExp(r'\b(?:all|every|each)\b').hasMatch(text) &&
      clauses.length == 1 &&
      !RegExp(r'\b(?:except|unless|without|but|other|not|from|before|after)\b')
          .hasMatch(text)) {
    final scope = RegExp(
            r'\b(?:all|every|each)\s+(?:(\d+|one|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve)\s+)?(.+?)\s+(?:packing )?(?:lists?|activities|checklists?)[.!?]*$')
        .firstMatch(text);
    if (scope != null) {
      final ids = {
        for (final e in snapshot.activitiesById.entries)
          if (e.value.tripName.trim().toLowerCase() == scope[2]!.trim()) e.key
      };
      final count = scope[1];
      final expected = count == null
          ? null
          : int.tryParse(count) ??
              'one two three four five six seven eight nine ten eleven twelve'
                      .split(' ')
                      .indexOf(count) +
                  1;
      final supplied = steps.map((e) => e['activityId']).toSet();
      String delta(Map s) => jsonEncode([s['addItems'], s['removeItems']]);
      if (ids.isEmpty ||
          !ids.containsAll(supplied) ||
          expected != null && expected != ids.length ||
          steps.any((s) => delta(s) != delta(steps.first))) {
        if (expected != null || steps.length == 8)
          return 'How many matching lists should I update? I could not verify the full set.';
      } else {
        for (final id in ids.difference(supplied)) {
          steps.add({...steps.first, 'activityId': id, 'stepId': 'bulk-$id'});
        }
      }
    }
  }
  return null;
}
