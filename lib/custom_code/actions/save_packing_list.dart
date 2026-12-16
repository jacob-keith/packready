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

import 'dart:async';
import 'package:collection/collection.dart';
import '/auth/firebase_auth/auth_util.dart';

// Keep one unresolved creation reference per account across route changes.
// The transaction reads this ref before writing, including after an ambiguous error.
final _packingDrafts = <String, DocumentReference>{};
final _creatingLists = <String>{};

Future<DocumentReference?> savePackingList(
  BuildContext context,
  String? tripName,
  String? activity,
  DateTime? leaveDate,
  bool? recurring,
  List<PackItemStruct>? items,
) =>
    savePackingListDraft(
      context,
      tripName,
      activity,
      leaveDate,
      recurring,
      items,
    );

Future<DocumentReference?> savePackingListDraft(
  BuildContext context,
  String? tripName,
  String? activity,
  DateTime? leaveDate,
  bool? recurring,
  List<PackItemStruct>? items, {
  String? location,
  PackingListsRecord? editing,
  bool itemsChanged = false,
}) async {
  final app = FFAppState();
  app.packingSaveMessage =
      'Could not save your activity. Reopen it or try again.';
  final user = currentUserReference;
  if (user == null ||
      tripName == null ||
      activity == null ||
      (leaveDate == null && editing == null) ||
      items == null ||
      (editing != null && editing.parentReference != user)) return null;
  if (editing == null && !_creatingLists.add(user.path)) {
    app.packingSaveMessage = 'An activity is still saving. Please wait.';
    return null;
  }
  final ref = editing?.reference ??
      (_packingDrafts[user.path] ??= PackingListsRecord.createDoc(user));
  try {
    final write = writePackingList(
      ref,
      tripName: tripName,
      activity: activity,
      leaveDate: leaveDate,
      recurring: recurring,
      items: items.map((i) => PackItemStruct.fromMap(i.toMap())).toList(),
      location: location,
      editing: editing,
      manualCreate: editing == null,
      itemsChanged: itemsChanged,
      maxAttempts: editing == null ? 1 : 5,
    );
    await write;
    if (editing == null && context.mounted && currentUserReference == user) {
      _packingDrafts.remove(user.path);
    }
    return currentUserReference == user ? ref : null;
  } on FirebaseException catch (e) {
    if (const {'unavailable', 'deadline-exceeded', 'network-request-failed'}
        .contains(e.code)) {
      app.packingSaveMessage =
          "Couldn't create your list. Please check your connection and try again.";
    }
    return null;
  } on TimeoutException {
    app.packingSaveMessage =
        "Couldn't create your list. Please check your connection and try again.";
    return null;
  } on StateError {
    if (editing == null) {
      _packingDrafts.remove(user.path);
      app.packingSaveMessage =
          'Check My Activities for the previous save before creating another list.';
    }
    return null;
  } finally {
    if (editing == null) _creatingLists.remove(user.path);
  }
}

Future<DateTime?> writePackingList(
  DocumentReference ref, {
  required String tripName,
  required String activity,
  required DateTime? leaveDate,
  required bool? recurring,
  required List<PackItemStruct> items,
  String? calendarEventKey,
  String? calendarId,
  String? calendarEventId,
  String? calendarEventTitle,
  String? calendarSource,
  List<int>? calendarWeekdays,
  List<String>? calendarExcludedDates,
  String? location,
  DateTime? endTime,
  bool calendarAllDay = false,
  bool completed = false,
  DateTime? previousLeaveDate,
  PackingListsRecord? editing,
  bool itemsChanged = false,
  bool manualCreate = false,
  int maxAttempts = 5,
}) async {
  final data = packingListCreationData(
    tripName: tripName,
    activity: activity,
    leaveDate: leaveDate,
    recurring: recurring,
    items: items,
    calendarEventKey: calendarEventKey,
    calendarId: calendarId,
    calendarEventId: calendarEventId,
    calendarEventTitle: calendarEventTitle,
    calendarSource: calendarSource,
    calendarWeekdays: calendarWeekdays,
    calendarExcludedDates: calendarExcludedDates,
    location: location,
    endTime: endTime,
    calendarAllDay: calendarAllDay,
    completed: completed,
  );
  final reminder = data['reminderTime'] as DateTime?;

  return FirebaseFirestore.instance.runTransaction<DateTime?>((
    transaction,
  ) async {
    final snapshot = await transaction.get(ref);
    if (editing != null) {
      if (!snapshot.exists) throw StateError('Activity was deleted');
      final saved = PackingListsRecord.fromSnapshot(snapshot);
      final update = <String, dynamic>{
        if (tripName != editing.tripName) 'tripName': data['tripName'],
        if (recurring != editing.recurring) 'recurring': data['recurring'],
        if ((location ?? '') != (editing.snapshotData['location'] ?? ''))
          'location': data['location'] ?? FieldValue.delete(),
      };
      if (leaveDate != null &&
          editing.leaveDate?.isAtSameMomentAs(leaveDate) != true) {
        update['leaveDate'] = data['leaveDate'];
        final lead = saved.snapshotData['reminderLeadMinutes'];
        if (lead is int) {
          update['reminderTime'] =
              packingReminderAt(leaveDate, lead) ?? FieldValue.delete();
        }
        final oldStart = saved.leaveDate;
        final oldEnd = saved.snapshotData['endTime'] as DateTime?;
        if (oldStart != null && oldEnd != null) {
          final wasAllDay = saved.snapshotData['calendarAllDay'] == true;
          final timed = leaveDate.hour != 0 || leaveDate.minute != 0;
          if (wasAllDay &&
              timed &&
              oldEnd ==
                  DateTime(oldStart.year, oldStart.month, oldStart.day + 1)) {
            update['calendarAllDay'] = false;
            update['endTime'] = leaveDate.add(const Duration(hours: 1));
          } else {
            update['endTime'] = leaveDate.add(oldEnd.difference(oldStart));
          }
        }
      }
      if (itemsChanged) {
        if (!const ListEquality<PackItemStruct>().equals(
          saved.items,
          editing.items,
        )) {
          throw StateError('Packing items changed');
        }
        update['items'] = data['items'];
        update['completed'] = data['completed'];
      }
      if (update.isNotEmpty) transaction.update(ref, update);
      return null;
    }
    if (snapshot.exists && manualCreate) {
      final prior = PackingListsRecord.fromSnapshot(snapshot);
      if (prior.tripName != tripName ||
          prior.activity != activity ||
          prior.leaveDate?.isAtSameMomentAs(leaveDate!) != true ||
          prior.recurring != (recurring ?? false) ||
          (prior.snapshotData['location'] ?? '') != (location ?? '') ||
          !const ListEquality<PackItemStruct>().equals(prior.items, items)) {
        throw StateError('Earlier submission differs from draft');
      }
      return null;
    }
    if (snapshot.exists) {
      if (previousLeaveDate == null ||
          leaveDate == null ||
          !leaveDate.isAfter(DateTime.now())) {
        return null;
      }
      final saved = PackingListsRecord.fromSnapshot(snapshot);
      if (saved.leaveDate?.isAtSameMomentAs(previousLeaveDate) != true) {
        return null;
      }
      final lead = saved.snapshotData['reminderLeadMinutes'];
      final next = lead is int ? packingReminderAt(leaveDate, lead) : null;
      transaction.update(ref, {
        'leaveDate': leaveDate,
        if (lead is int) 'reminderTime': next ?? FieldValue.delete(),
      });
      return next;
    }
    transaction.set(ref, data);
    return reminder;
  }, maxAttempts: maxAttempts);
}

Map<String, dynamic> packingListCreationData({
  required String tripName,
  required String activity,
  required DateTime? leaveDate,
  required bool? recurring,
  required List<PackItemStruct> items,
  String? calendarEventKey,
  String? calendarId,
  String? calendarEventId,
  String? calendarEventTitle,
  String? calendarSource,
  List<int>? calendarWeekdays,
  List<String>? calendarExcludedDates,
  String? location,
  DateTime? endTime,
  bool calendarAllDay = false,
  bool completed = false,
}) {
  final lead = defaultPackingLead();
  final reminder =
      leaveDate == null ? null : packingReminderAt(leaveDate, lead);

  return {
    'reminderQueuedMs': <int>[],
    if (lead != null) 'reminderLeadMinutes': lead,
    ...createPackingListsRecordData(
      tripName: tripName,
      activity: activity,
      leaveDate: leaveDate,
      createdTime: DateTime.now(),
      recurring: recurring,
      completed: items.isNotEmpty && items.every((item) => item.packed),
      reminderTime: reminder,
    ),
    ...mapToFirestore({'items': getPackItemListFirestoreData(items)}),
    if (calendarEventKey != null) 'calendarEventKey': calendarEventKey,
    if (calendarId != null && calendarId.isNotEmpty) 'calendarId': calendarId,
    if (calendarEventId != null) 'calendarEventId': calendarEventId,
    if (calendarEventTitle != null) 'calendarEventTitle': calendarEventTitle,
    if (calendarSource != null) 'calendarSource': calendarSource,
    if (calendarWeekdays != null && calendarWeekdays.isNotEmpty)
      'calendarWeekdays': calendarWeekdays,
    if (calendarExcludedDates != null && calendarExcludedDates.isNotEmpty)
      'calendarExcludedDates': calendarExcludedDates,
    if (location != null && location.isNotEmpty) 'location': location,
    if (endTime != null) 'endTime': endTime,
    if (calendarAllDay) 'calendarAllDay': true,
  };
}

int? defaultPackingLead() {
  return switch (currentUserDocument?.defaultReminder) {
    '30 mins before' => 30,
    '1 hour before leaving' => 60,
    '2 hours before' => 120,
    '1 day before' => 1440,
    _ => null,
  };
}

DateTime? packingReminderAt(DateTime leaveDate, int? minutes) {
  final candidate =
      minutes == null ? null : leaveDate.subtract(Duration(minutes: minutes));
  return candidate != null && candidate.isAfter(DateTime.now())
      ? candidate
      : null;
}
