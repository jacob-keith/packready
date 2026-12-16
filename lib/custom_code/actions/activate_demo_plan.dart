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

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

Future<void> activateDemoPlan(BuildContext context, String plan) async {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null || !['free', 'monthly', 'yearly'].contains(plan)) return;
  final db = FirebaseFirestore.instance;
  final user = db.collection('users').doc(uid);
  final free = plan == 'free';
  String message;
  try {
    await db.runTransaction((tx) async {
      final prior = (await tx.get(user)).data();
      if (FirebaseAuth.instance.currentUser?.uid != uid) {
        throw StateError('Account changed');
      }
      final now = DateTime.now().toUtc();
      final target =
          DateTime.utc(now.year, now.month + (plan == 'monthly' ? 1 : 12));
      final lastDay = DateTime.utc(target.year, target.month + 1, 0).day;
      final expiry = DateTime.utc(
          target.year,
          target.month,
          now.day > lastDay ? lastDay : now.day,
          now.hour,
          now.minute,
          now.second,
          now.millisecond,
          now.microsecond);
      final oldExpiry = prior?['subscriptionExpiresAt'];
      final keepPreference = !free &&
          ['monthly', 'yearly'].contains(prior?['subscriptionPlan']) &&
          oldExpiry is Timestamp &&
          oldExpiry.toDate().isAfter(now) &&
          prior?['aiSuggestionsEnabled'] == true;
      tx.set(
          user,
          {
            'subscriptionPlan': plan,
            'subscriptionStartedAt':
                free ? FieldValue.delete() : FieldValue.serverTimestamp(),
            'subscriptionExpiresAt':
                free ? FieldValue.delete() : Timestamp.fromDate(expiry),
            'aiSuggestionsEnabled': keepPreference,
          },
          SetOptions(merge: true));
    });
    message = free
        ? 'Free plan activated.'
        : (plan == 'monthly'
            ? 'Premium Monthly demo activated.'
            : 'Premium Yearly demo activated.');
  } on FirebaseException catch (error) {
    message =
        'Plan was not saved (${error.code}). ${error.message ?? "Try again."}';
  } catch (_) {
    message = 'Plan was not saved. Sign in again and retry.';
  }
  if (context.mounted && FirebaseAuth.instance.currentUser?.uid == uid) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}
