import '/auth/firebase_auth/auth_util.dart';
import '/backend/backend.dart';
import '/components/sign_in_&_setup/google_signin_button/google_signin_button_widget.dart';
import '/flutter_flow/flutter_flow_icon_button.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import 'dart:ui';
import '/index.dart';
import 'package:cloud_firestore/cloud_firestore.dart' hide Type;
import 'signup_widget.dart' show SignupWidget;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

class SignupModel extends FlutterFlowModel<SignupWidget> {
  ///  State fields for stateful widgets in this page.

  final formKey = GlobalKey<FormState>();
  // State field(s) for txt_Email widget.
  FocusNode? txtEmailFocusNode;
  TextEditingController? txtEmailTextController;
  String? Function(BuildContext, String?)? txtEmailTextControllerValidator;
  String? _txtEmailTextControllerValidator(BuildContext context, String? val) {
    if (val == null || val.isEmpty) {
      return 'Email is required';
    }

    if (!RegExp(kTextValidatorEmailRegex).hasMatch(val)) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  // State field(s) for txt_password widget.
  FocusNode? txtPasswordFocusNode;
  TextEditingController? txtPasswordTextController;
  String? Function(BuildContext, String?)? txtPasswordTextControllerValidator;
  String? _txtPasswordTextControllerValidator(
      BuildContext context, String? val) {
    if (val == null || val.isEmpty) {
      return 'Password is required';
    }

    if (val.length < 8) {
      return 'Password must be at least 8 characters long.';
    }

    if (!RegExp('^(?=.*\\d)(?=.*[\\W_]).{8,}\$').hasMatch(val)) {
      return 'please enter a password that requires at least 8 characters, at least one number, and at least one special character';
    }
    return null;
  }

  // State field(s) for txt_confirmpassword widget.
  FocusNode? txtConfirmpasswordFocusNode;
  TextEditingController? txtConfirmpasswordTextController;
  String? Function(BuildContext, String?)?
      txtConfirmpasswordTextControllerValidator;
  String? _txtConfirmpasswordTextControllerValidator(
      BuildContext context, String? val) {
    if (val == null || val.isEmpty) {
      return 'Please Confirm Password';
    }

    if (!RegExp('^(?=.*\\d)(?=.*[\\W_]).{8,}\$').hasMatch(val)) {
      return 'please enter a password that requires at least 8 characters, at least one number, and at least one special character';
    }
    return null;
  }

  // Model for google_signin_button component.
  late GoogleSigninButtonModel googleSigninButtonModel;

  @override
  void initState(BuildContext context) {
    txtEmailTextControllerValidator = _txtEmailTextControllerValidator;
    txtPasswordTextControllerValidator = _txtPasswordTextControllerValidator;
    txtConfirmpasswordTextControllerValidator =
        _txtConfirmpasswordTextControllerValidator;
    googleSigninButtonModel =
        createModel(context, () => GoogleSigninButtonModel());
  }

  @override
  void dispose() {
    txtEmailFocusNode?.dispose();
    txtEmailTextController?.dispose();

    txtPasswordFocusNode?.dispose();
    txtPasswordTextController?.dispose();

    txtConfirmpasswordFocusNode?.dispose();
    txtConfirmpasswordTextController?.dispose();

    googleSigninButtonModel.dispose();
  }
}
