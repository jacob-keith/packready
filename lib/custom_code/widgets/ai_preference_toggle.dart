// Automatic FlutterFlow imports
import '/backend/backend.dart';
import '/backend/schema/structs/index.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/app_events/index.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/widgets/index.dart'; // Imports other custom widgets
import '/custom_code/actions/index.dart'; // Imports custom actions
import '/flutter_flow/custom_functions.dart'; // Imports custom functions
import 'package:flutter/material.dart' hide RepeatMode;
// Begin custom widget code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '/custom_code/actions/save_ai_preference.dart'
    show SuggestionAccess, saveAiPreference;
import '/flutter_flow/flutter_flow_theme.dart';

class AiPreferenceToggle extends StatefulWidget {
  const AiPreferenceToggle(
      {super.key, this.width, this.height, this.locked = false});
  final bool locked;
  final double? width;
  final double? height;

  @override
  State<AiPreferenceToggle> createState() => _AiPreferenceToggleState();
}

class _AiPreferenceToggleState extends State<AiPreferenceToggle> {
  late final users = FirebaseAuth.instance.authStateChanges();

  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
        stream: users,
        initialData: FirebaseAuth.instance.currentUser,
        builder: (context, user) {
          final id = user.data?.uid;
          return SizedBox(
              width: widget.width,
              height: widget.height,
              child: widget.locked
                  ? const Switch(value: false, onChanged: null)
                  : id == null
                      ? const Center(
                          child: CircularProgressIndicator.adaptive())
                      : _SavedToggle(key: ValueKey(id), id: id));
        },
      );
}

class _SavedToggle extends StatefulWidget {
  const _SavedToggle({super.key, required this.id});
  final String id;
  @override
  State<_SavedToggle> createState() => _SavedToggleState();
}

class _SavedToggleState extends State<_SavedToggle> {
  late final snapshots = SuggestionAccess.user(widget.id).snapshots();
  bool? pending;

  Future<void> save(bool value) async {
    if (pending != null || SuggestionAccess.uid != widget.id) return;
    setState(() => pending = value);
    final saved = await saveAiPreference(value);
    if (!mounted) return;
    setState(() => pending = null);
    if (!saved)
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Could not save AI Suggestions. Try again.')));
  }

  @override
  Widget build(BuildContext context) =>
      StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: snapshots,
        builder: (context, snapshot) {
          if (snapshot.hasError)
            return const Tooltip(
                message: 'Could not load AI Suggestions',
                child: Icon(Icons.error_outline));
          if (!snapshot.hasData)
            return const Center(child: CircularProgressIndicator.adaptive());
          final theme = FlutterFlowTheme.of(context);
          final value =
              snapshot.data!.data()?['aiSuggestionsEnabled'] as bool? ?? false;
          return Switch.adaptive(
              value: pending ?? value,
              onChanged: pending == null ? save : null,
              activeTrackColor: theme.primary,
              inactiveTrackColor: theme.alternate,
              inactiveThumbColor: theme.primaryBackground);
        },
      );
}
