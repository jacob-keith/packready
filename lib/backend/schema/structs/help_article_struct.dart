// ignore_for_file: unnecessary_getters_setters

import 'package:cloud_firestore/cloud_firestore.dart' hide Type;

import '/backend/schema/util/firestore_util.dart';
import '/backend/schema/util/schema_util.dart';

import 'index.dart';
import '/flutter_flow/flutter_flow_util.dart';

class HelpArticleStruct extends FFFirebaseStruct {
  HelpArticleStruct({
    String? title,
    String? body,
    String? topicId,
    FirestoreUtilData firestoreUtilData = const FirestoreUtilData(),
  })  : _title = title,
        _body = body,
        _topicId = topicId,
        super(firestoreUtilData);

  // "title" field.
  String? _title;
  String get title => _title ?? '';
  set title(String? val) => _title = val;

  bool hasTitle() => _title != null;

  // "body" field.
  String? _body;
  String get body => _body ?? '';
  set body(String? val) => _body = val;

  bool hasBody() => _body != null;

  // "topicId" field.
  String? _topicId;
  String get topicId => _topicId ?? '';
  set topicId(String? val) => _topicId = val;

  bool hasTopicId() => _topicId != null;

  static HelpArticleStruct fromMap(Map<String, dynamic> data) =>
      HelpArticleStruct(
        title: data['title'] as String?,
        body: data['body'] as String?,
        topicId: data['topicId'] as String?,
      );

  static HelpArticleStruct? maybeFromMap(dynamic data) => data is Map
      ? HelpArticleStruct.fromMap(data.cast<String, dynamic>())
      : null;

  Map<String, dynamic> toMap() => {
        'title': _title,
        'body': _body,
        'topicId': _topicId,
      }.withoutNulls;

  @override
  Map<String, dynamic> toSerializableMap() => {
        'title': serializeParam(
          _title,
          ParamType.String,
        ),
        'body': serializeParam(
          _body,
          ParamType.String,
        ),
        'topicId': serializeParam(
          _topicId,
          ParamType.String,
        ),
      }.withoutNulls;

  static HelpArticleStruct fromSerializableMap(Map<String, dynamic> data) =>
      HelpArticleStruct(
        title: deserializeParam(
          data['title'],
          ParamType.String,
          false,
        ),
        body: deserializeParam(
          data['body'],
          ParamType.String,
          false,
        ),
        topicId: deserializeParam(
          data['topicId'],
          ParamType.String,
          false,
        ),
      );

  @override
  String toString() => 'HelpArticleStruct(${toMap()})';

  @override
  bool operator ==(Object other) {
    return other is HelpArticleStruct &&
        title == other.title &&
        body == other.body &&
        topicId == other.topicId;
  }

  @override
  int get hashCode => const ListEquality().hash([title, body, topicId]);
}

HelpArticleStruct createHelpArticleStruct({
  String? title,
  String? body,
  String? topicId,
  Map<String, dynamic> fieldValues = const {},
  bool clearUnsetFields = true,
  bool create = false,
  bool delete = false,
}) =>
    HelpArticleStruct(
      title: title,
      body: body,
      topicId: topicId,
      firestoreUtilData: FirestoreUtilData(
        clearUnsetFields: clearUnsetFields,
        create: create,
        delete: delete,
        fieldValues: fieldValues,
      ),
    );

HelpArticleStruct? updateHelpArticleStruct(
  HelpArticleStruct? helpArticle, {
  bool clearUnsetFields = true,
  bool create = false,
}) =>
    helpArticle
      ?..firestoreUtilData = FirestoreUtilData(
        clearUnsetFields: clearUnsetFields,
        create: create,
      );

void addHelpArticleStructData(
  Map<String, dynamic> firestoreData,
  HelpArticleStruct? helpArticle,
  String fieldName, [
  bool forFieldValue = false,
]) {
  firestoreData.remove(fieldName);
  if (helpArticle == null) {
    return;
  }
  if (helpArticle.firestoreUtilData.delete) {
    firestoreData[fieldName] = FieldValue.delete();
    return;
  }
  final clearFields =
      !forFieldValue && helpArticle.firestoreUtilData.clearUnsetFields;
  if (clearFields) {
    firestoreData[fieldName] = <String, dynamic>{};
  }
  final helpArticleData =
      getHelpArticleFirestoreData(helpArticle, forFieldValue);
  final nestedData =
      helpArticleData.map((k, v) => MapEntry('$fieldName.$k', v));

  final mergeFields = helpArticle.firestoreUtilData.create || clearFields;
  firestoreData
      .addAll(mergeFields ? mergeNestedFields(nestedData) : nestedData);
}

Map<String, dynamic> getHelpArticleFirestoreData(
  HelpArticleStruct? helpArticle, [
  bool forFieldValue = false,
]) {
  if (helpArticle == null) {
    return {};
  }
  final firestoreData = mapToFirestore(helpArticle.toMap());

  // Add any Firestore field values
  mapToFirestore(helpArticle.firestoreUtilData.fieldValues)
      .forEach((k, v) => firestoreData[k] = v);

  return forFieldValue ? mergeNestedFields(firestoreData) : firestoreData;
}

List<Map<String, dynamic>> getHelpArticleListFirestoreData(
  List<HelpArticleStruct>? helpArticles,
) =>
    helpArticles?.map((e) => getHelpArticleFirestoreData(e, true)).toList() ??
    [];
