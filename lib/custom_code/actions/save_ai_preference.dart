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

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

Future<bool> saveAiPreference(bool? enabled) async {
  final id = SuggestionAccess.uid;
  if (id == null || enabled == null) return false;
  if (!enabled) SuggestionAccess.revision++;
  try {
    final ref = SuggestionAccess.user(id);
    await FirebaseFirestore.instance.runTransaction((tx) async {
      final record = (await tx.get(ref)).data();
      final expiry = record?['subscriptionExpiresAt'];
      if (SuggestionAccess.uid != id ||
          !['monthly', 'yearly'].contains(record?['subscriptionPlan']) ||
          expiry is! Timestamp ||
          !expiry.toDate().isAfter(DateTime.now())) {
        throw StateError('Active Premium required');
      }
      tx.update(ref, {'aiSuggestionsEnabled': enabled});
    });
    return true;
  } catch (_) {
    return false;
  }
}

class AiSuggestionsDisabled implements Exception {
  static const message = 'Turn on AI Suggestions in Settings to use AI search.';
}

class SuggestionAccess {
  static int revision = 0;
  static String? get uid => FirebaseAuth.instance.currentUser?.uid;
  static DocumentReference<Map<String, dynamic>> user(String id) =>
      FirebaseFirestore.instance.collection('users').doc(id);

  static Future<void> requireEnabled(String id) async {
    final snapshot =
        await user(id).get(const GetOptions(source: Source.server));
    final data = snapshot.data();
    final expiry = data?['subscriptionExpiresAt'];
    if (uid != id ||
        !['monthly', 'yearly'].contains(data?['subscriptionPlan']) ||
        expiry is! Timestamp ||
        !expiry.toDate().isAfter(DateTime.now()) ||
        snapshot.data()?['aiSuggestionsEnabled'] != true) {
      throw AiSuggestionsDisabled();
    }
  }

  static Future<T> run<T>(Future<T> Function() request) async {
    final id = uid;
    final version = revision;
    if (id == null) throw AiSuggestionsDisabled();
    await requireEnabled(id);
    if (revision != version) throw AiSuggestionsDisabled();
    final result = await request();
    await requireEnabled(id);
    if (revision != version) throw AiSuggestionsDisabled();
    return result;
  }
}
