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

import '/auth/firebase_auth/auth_util.dart';
import '/backend/push_notifications/push_notifications_util.dart';
import '/custom_code/actions/calendar_studio.dart'
    show calendarSeriesMatchesDate;

Future<PackReadyReminderWriteResultStruct?> writePackReadyReminder(
  String? operation,
  String? listPath,
  DateTime? due,
  String? note,
) async {
  PackReadyReminderWriteResultStruct result(String status, [String? message]) =>
      PackReadyReminderWriteResultStruct(status: status, message: message);

  final user = currentUserReference;
  if (operation == null) return result('error', 'Choose a reminder operation.');
  if (user == null) return result('error', 'Sign in to manage reminders.');
  final id = listPath?.split('/').last;
  if (id == null || id.isEmpty) {
    return result('error', 'Choose an activity.');
  }

  try {
    final ref = PackingListsRecord.createDoc(user, id: id);
    if (ref.path != listPath) return result('error', 'Choose an activity.');
    if (operation == 'queue') {
      final warning = await reconcileReminder(ref);
      return warning == null ? result('saved') : result('error', warning);
    }
    final requested = due;
    final response = await ref.firestore.runTransaction((tx) async {
      final snapshot = await tx.get(ref);
      if (!snapshot.exists)
        return result('error', 'Activity no longer available.');
      final trip = PackingListsRecord.fromSnapshot(snapshot);
      final data = trip.snapshotData;
      final now = DateTime.now();
      final existing = trip.reminderTime;
      final live = existing != null && existing.isAfter(now);
      if (operation == 'remove') {
        tx.update(ref, {
          'reminderTime': FieldValue.delete(),
          'reminderNote': FieldValue.delete(),
          'reminderLeadMinutes': FieldValue.delete(),
        });
        return result(
            'saved',
            live || reminderReceipts(data).isNotEmpty
                ? 'Reminder removed. $reminderStale'
                : 'Reminder removed.');
      }
      final suggest = operation == 'suggest';
      if (skippedReminderDeparture(trip)) {
        final lead = data['reminderLeadMinutes'];
        final retry = lead is int &&
            requested != null &&
            (existing?.isAtSameMomentAs(requested) == true ||
                trip.leaveDate!
                    .subtract(Duration(minutes: lead))
                    .isAtSameMomentAs(requested));
        if (suggest || retry) {
          return result(
              'error', 'This occurrence was skipped. Choose a different time.');
        }
      }
      if (suggest && live) {
        return PackReadyReminderWriteResultStruct(
          status: 'edit',
          date: existing.toLocal(),
          note: trip.reminderNote,
        );
      }
      final target = suggest
          ? trip.leaveDate?.subtract(const Duration(days: 1))
          : requested;
      if (target == null || !target.isAfter(now)) {
        if (suggest) return result('new');
        return result(
            'error',
            target == null
                ? 'Choose a date and time.'
                : 'Choose a time in the future.');
      }
      final moved = existing?.isAtSameMomentAs(target) != true;
      final text = (suggest ? trip.reminderNote : note ?? '').trim();
      if (moved || text != trip.reminderNote) {
        tx.update(ref, {
          'reminderTime': target,
          'reminderNote': text,
          if (moved)
            'reminderLeadMinutes': suggest ? 1440 : FieldValue.delete(),
          if (moved && !data.containsKey('reminderQueuedMs'))
            'reminderQueuedMs': <int>[],
        });
      }
      return result('saved', moved && live ? reminderStale : '');
    });
    if (operation == 'remove' || response.status != 'saved') return response;
    final warning = await reconcileReminder(ref);
    final messages = {
      if (response.message.isNotEmpty) response.message,
      if (warning != null) warning
    };
    return messages.isEmpty
        ? response
        : result('queueWarning', messages.join(' '));
  } catch (_) {
    return result(
        'error',
        switch (operation) {
          'remove' => 'Could not remove the reminder. Try again.',
          'suggest' => 'Could not add the reminder. Try again.',
          _ =>
            'Could not save the reminder. Check your connection and try again.',
        });
  }
}

// Owned by writePackReadyReminder. The FlutterFlow queue is create-only.
// A committed queue write and its receipt are inseparable.
const reminderRetry =
    'Push not confirmed. Open Reminders and save the same time to retry.';
const reminderStale = 'Previously queued alerts may still arrive.';
const reminderUnknown = 'Older reminder. Push status is unknown.';

// Keep the series anchor for future matches. Never schedule a skipped occurrence.
bool skippedReminderDeparture(PackingListsRecord trip) {
  final start = trip.leaveDate?.toLocal();
  return start != null && !calendarSeriesMatchesDate(trip, start);
}

List<int> reminderReceipts(Map data) =>
    (data['reminderQueuedMs'] as List? ?? const [])
        .whereType<int>()
        .where((ms) => ms > DateTime.now().millisecondsSinceEpoch)
        .toList();

Future<String?> reconcileReminder(DocumentReference ref) async {
  final user = currentUserReference;
  if (user == null || ref.parent != PackingListsRecord.collection(user)) {
    return reminderRetry;
  }
  try {
    final db = ref.firestore;
    return await db.runTransaction<String?>((tx) async {
      final snap = await tx.get(ref);
      if (!snap.exists) return null;
      final trip = PackingListsRecord.fromSnapshot(snap);
      final data = trip.snapshotData;
      final due =
          data['reminderLeadMinutes'] is int && skippedReminderDeparture(trip)
              ? null
              : trip.reminderTime;
      final queued = reminderReceipts(data);
      final stale = queued.any((ms) => ms != due?.millisecondsSinceEpoch);
      if (due == null ||
          !due.isAfter(DateTime.now()) ||
          queued.contains(due.millisecondsSinceEpoch)) {
        return stale ? reminderStale : null;
      }
      // Old releases did not record the outcome. Never duplicate an unknown send.
      if (!data.containsKey('reminderQueuedMs')) return reminderUnknown;
      final title = trip.tripName.trim();
      final activity = trip.activity.trim();
      tx.set(db.collection(kUserPushNotificationsCollectionName).doc(), {
        'notification_title': title.isNotEmpty
            ? title
            : (activity.isNotEmpty ? activity : 'Untitled activity'),
        'notification_text': 'Finish packing for your trip.',
        'scheduled_time': due,
        'notification_sound': 'default',
        'user_refs': user.path,
        'initial_page_name': 'PackingList',
        'parameter_data': serializeParameterData({'listRef': ref}),
        'sender': user,
        'timestamp': FieldValue.serverTimestamp(),
      });
      tx.update(ref, {
        'reminderQueuedMs': [...queued, due.millisecondsSinceEpoch]
      });
      return stale ? reminderStale : null;
    });
  } catch (_) {
    return reminderRetry;
  }
}

void showReminderWarning(BuildContext context, String? warning) {
  if (warning != null && context.mounted) {
    ScaffoldMessenger.maybeOf(context)
        ?.showSnackBar(SnackBar(content: Text(warning)));
  }
}

Future<void> reconcileReminders(
    BuildContext context, Iterable<DocumentReference> refs) async {
  final warnings = <String>{};
  final pending = refs.toSet().toList();
  for (var i = 0; i < pending.length; i += 8) {
    final results =
        await Future.wait(pending.skip(i).take(8).map(reconcileReminder));
    warnings.addAll(results.whereType<String>());
  }
  if (warnings.isNotEmpty) showReminderWarning(context, warnings.join(' '));
}
