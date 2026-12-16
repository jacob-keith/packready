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

import '/custom_code/actions/watch_pack_ready_connections.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

Future<bool> checkDemoAccess(
    BuildContext context, String feature, String recipient) async {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return false;
  final db = FirebaseFirestore.instance;
  final user = db.collection('users').doc(uid);
  const server = GetOptions(source: Source.server);
  String message;
  try {
    final record = (await user.get(server)).data();
    final until = record?['subscriptionExpiresAt'];
    bool allowed =
        ['monthly', 'yearly'].contains(record?['subscriptionPlan']) &&
            until is Timestamp &&
            until.toDate().isAfter(DateTime.now());
    if (!allowed && feature == 'template') {
      allowed =
          (await user.collection('checklistTemplates').limit(3).get(server))
                  .size <
              3;
    } else if (!allowed && feature == 'share') {
      final sent = await db
          .collection('shared_items')
          .where('senderId', isEqualTo: uid)
          .get(server);
      final peers = sent.docs.map((row) => row.data()['recipientId']).toSet();
      final store = PackReadyConnectionsStore(uid);
      final prefs = await store.demoPrefs;
      for (final friend in PackReadyDemoFriend.values) {
        if (store.demoSent(prefs, friend).isNotEmpty)
          peers.add('demo:${friend.name}');
      }
      allowed = peers.contains(recipient) || peers.isEmpty;
    }
    if (!context.mounted || FirebaseAuth.instance.currentUser?.uid != uid)
      return false;
    if (allowed && feature == 'ai' && record?['aiSuggestionsEnabled'] != true) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content:
              Text('Turn on AI Suggestions in Settings to use this feature.')));
      return false;
    }
    if (allowed) return true;
    message = feature == 'template'
        ? 'Free includes three templates. Upgrade to create another.'
        : feature == 'share'
            ? 'Free includes one sharing recipient.'
            : 'This feature requires Demo Premium.';
  } catch (_) {
    if (context.mounted)
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
              'Could not verify your plan. Check your connection and try again.')));
    return false;
  }
  final upgrade = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
            content: Text(message),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(dialog, false),
                  child: const Text('Close')),
              TextButton(
                  onPressed: () => Navigator.pop(dialog, true),
                  child: const Text('View plans')),
            ],
          ));
  if (upgrade == true && context.mounted)
    context.pushNamed('SubscriptionPlans');
  return false;
}
