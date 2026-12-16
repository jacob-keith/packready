import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:timeago/timeago.dart' as timeago;
import '/flutter_flow/custom_functions.dart';
import '/flutter_flow/lat_lng.dart';
import '/flutter_flow/place.dart';
import '/flutter_flow/uploaded_file.dart';
import '/backend/backend.dart';
import 'package:cloud_firestore/cloud_firestore.dart' hide Type;
import '/backend/schema/structs/index.dart';
import '/flutter_flow/ff_builtin_enums.dart';
import '/auth/firebase_auth/auth_util.dart';

/// DSL custom function packReadyReminderActivityOptions
List<String>? packReadyReminderActivityOptions(
  List<PackReadyReminderRowStruct>? rows,
  bool? labels,
) {
  final options = rows ?? const <PackReadyReminderRowStruct>[];
  if (labels != true) return options.map((row) => row.listPath).toList();
  final seen = <String>{};
  final duplicates = {
    for (final row in options)
      if (!seen.add(row.title)) row.title
  };
  return [
    for (final row in options)
      if (duplicates.contains(row.title) && row.date != null)
        row.title + ' · ' + DateFormat('MMM d, h:mm a').format(row.date!)
      else
        row.title,
  ];
}
