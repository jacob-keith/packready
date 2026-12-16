// ignore_for_file: unnecessary_getters_setters

import 'package:cloud_firestore/cloud_firestore.dart' hide Type;

import '/backend/schema/util/firestore_util.dart';
import '/backend/schema/util/schema_util.dart';

import 'index.dart';
import '/flutter_flow/flutter_flow_util.dart';

class HelpTopicStruct extends FFFirebaseStruct {
  HelpTopicStruct({
    String? title,
    String? subtitle,
    String? id,
    FirestoreUtilData firestoreUtilData = const FirestoreUtilData(),
  })  : _title = title,
        _subtitle = subtitle,
        _id = id,
        super(firestoreUtilData);

  // "title" field.
  String? _title;
  String get title => _title ?? '';
  set title(String? val) => _title = val;

  bool hasTitle() => _title != null;

  // "subtitle" field.
  String? _subtitle;
  String get subtitle => _subtitle ?? '';
  set subtitle(String? val) => _subtitle = val;

  bool hasSubtitle() => _subtitle != null;

  // "id" field.
  String? _id;
  String get id => _id ?? '';
  set id(String? val) => _id = val;

  bool hasId() => _id != null;

  static HelpTopicStruct fromMap(Map<String, dynamic> data) => HelpTopicStruct(
        title: data['title'] as String?,
        subtitle: data['subtitle'] as String?,
        id: data['id'] as String?,
      );

  static HelpTopicStruct? maybeFromMap(dynamic data) => data is Map
      ? HelpTopicStruct.fromMap(data.cast<String, dynamic>())
      : null;

  Map<String, dynamic> toMap() => {
        'title': _title,
        'subtitle': _subtitle,
        'id': _id,
      }.withoutNulls;

  @override
  Map<String, dynamic> toSerializableMap() => {
        'title': serializeParam(
          _title,
          ParamType.String,
        ),
        'subtitle': serializeParam(
          _subtitle,
          ParamType.String,
        ),
        'id': serializeParam(
          _id,
          ParamType.String,
        ),
      }.withoutNulls;

  static HelpTopicStruct fromSerializableMap(Map<String, dynamic> data) =>
      HelpTopicStruct(
        title: deserializeParam(
          data['title'],
          ParamType.String,
          false,
        ),
        subtitle: deserializeParam(
          data['subtitle'],
          ParamType.String,
          false,
        ),
        id: deserializeParam(
          data['id'],
          ParamType.String,
          false,
        ),
      );

  @override
  String toString() => 'HelpTopicStruct(${toMap()})';

  @override
  bool operator ==(Object other) {
    return other is HelpTopicStruct &&
        title == other.title &&
        subtitle == other.subtitle &&
        id == other.id;
  }

  @override
  int get hashCode => const ListEquality().hash([title, subtitle, id]);
}

HelpTopicStruct createHelpTopicStruct({
  String? title,
  String? subtitle,
  String? id,
  Map<String, dynamic> fieldValues = const {},
  bool clearUnsetFields = true,
  bool create = false,
  bool delete = false,
}) =>
    HelpTopicStruct(
      title: title,
      subtitle: subtitle,
      id: id,
      firestoreUtilData: FirestoreUtilData(
        clearUnsetFields: clearUnsetFields,
        create: create,
        delete: delete,
        fieldValues: fieldValues,
      ),
    );

HelpTopicStruct? updateHelpTopicStruct(
  HelpTopicStruct? helpTopic, {
  bool clearUnsetFields = true,
  bool create = false,
}) =>
    helpTopic
      ?..firestoreUtilData = FirestoreUtilData(
        clearUnsetFields: clearUnsetFields,
        create: create,
      );

void addHelpTopicStructData(
  Map<String, dynamic> firestoreData,
  HelpTopicStruct? helpTopic,
  String fieldName, [
  bool forFieldValue = false,
]) {
  firestoreData.remove(fieldName);
  if (helpTopic == null) {
    return;
  }
  if (helpTopic.firestoreUtilData.delete) {
    firestoreData[fieldName] = FieldValue.delete();
    return;
  }
  final clearFields =
      !forFieldValue && helpTopic.firestoreUtilData.clearUnsetFields;
  if (clearFields) {
    firestoreData[fieldName] = <String, dynamic>{};
  }
  final helpTopicData = getHelpTopicFirestoreData(helpTopic, forFieldValue);
  final nestedData = helpTopicData.map((k, v) => MapEntry('$fieldName.$k', v));

  final mergeFields = helpTopic.firestoreUtilData.create || clearFields;
  firestoreData
      .addAll(mergeFields ? mergeNestedFields(nestedData) : nestedData);
}

Map<String, dynamic> getHelpTopicFirestoreData(
  HelpTopicStruct? helpTopic, [
  bool forFieldValue = false,
]) {
  if (helpTopic == null) {
    return {};
  }
  final firestoreData = mapToFirestore(helpTopic.toMap());

  // Add any Firestore field values
  mapToFirestore(helpTopic.firestoreUtilData.fieldValues)
      .forEach((k, v) => firestoreData[k] = v);

  return forFieldValue ? mergeNestedFields(firestoreData) : firestoreData;
}

List<Map<String, dynamic>> getHelpTopicListFirestoreData(
  List<HelpTopicStruct>? helpTopics,
) =>
    helpTopics?.map((e) => getHelpTopicFirestoreData(e, true)).toList() ?? [];
