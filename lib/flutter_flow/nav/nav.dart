import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:page_transition/page_transition.dart';
import 'package:provider/provider.dart';
import '/backend/backend.dart';
import '/backend/schema/structs/index.dart';

import '/auth/base_auth_user_provider.dart';

import '/backend/push_notifications/push_notifications_handler.dart'
    show PushNotificationsHandler;
import '/main.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/lat_lng.dart';
import '/flutter_flow/place.dart';
import '/flutter_flow/flutter_flow_util.dart';
import 'serialization_util.dart';

import '/index.dart';

export 'package:go_router/go_router.dart';
export 'serialization_util.dart';

const kTransitionInfoKey = '__transition_info__';

GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

class AppStateNotifier extends ChangeNotifier {
  AppStateNotifier._();

  static AppStateNotifier? _instance;
  static AppStateNotifier get instance => _instance ??= AppStateNotifier._();

  BaseAuthUser? initialUser;
  BaseAuthUser? user;
  bool showSplashImage = true;
  String? _redirectLocation;

  /// Determines whether the app will refresh and build again when a sign
  /// in or sign out happens. This is useful when the app is launched or
  /// on an unexpected logout. However, this must be turned off when we
  /// intend to sign in/out and then navigate or perform any actions after.
  /// Otherwise, this will trigger a refresh and interrupt the action(s).
  bool notifyOnAuthChange = true;

  bool get loading => user == null || showSplashImage;
  bool get loggedIn => user?.loggedIn ?? false;
  bool get initiallyLoggedIn => initialUser?.loggedIn ?? false;
  bool get shouldRedirect => loggedIn && _redirectLocation != null;

  String getRedirectLocation() => _redirectLocation!;
  bool hasRedirect() => _redirectLocation != null;
  void setRedirectLocationIfUnset(String loc) => _redirectLocation ??= loc;
  void clearRedirectLocation() => _redirectLocation = null;

  /// Mark as not needing to notify on a sign in / out when we intend
  /// to perform subsequent actions (such as navigation) afterwards.
  void updateNotifyOnAuthChange(bool notify) => notifyOnAuthChange = notify;

  void update(BaseAuthUser newUser) {
    final shouldUpdate =
        user?.uid == null || newUser.uid == null || user?.uid != newUser.uid;
    initialUser ??= newUser;
    user = newUser;
    // Refresh the app on auth change unless explicitly marked otherwise.
    // No need to update unless the user has changed.
    if (notifyOnAuthChange && shouldUpdate) {
      notifyListeners();
    }
    // Once again mark the notifier as needing to update on auth change
    // (in order to catch sign in / out events).
    updateNotifyOnAuthChange(true);
  }

  void stopShowingSplashImage() {
    showSplashImage = false;
    notifyListeners();
  }
}

GoRouter createRouter(AppStateNotifier appStateNotifier) => GoRouter(
      initialLocation: '/',
      debugLogDiagnostics: true,
      refreshListenable: appStateNotifier,
      navigatorKey: appNavigatorKey,
      errorBuilder: (context, state) =>
          appStateNotifier.loggedIn ? MainscreenWidget() : LoginWidget(),
      routes: [
        FFRoute(
          name: '_initialize',
          path: '/',
          builder: (context, _) =>
              appStateNotifier.loggedIn ? MainscreenWidget() : LoginWidget(),
        ),
        FFRoute(
          name: SignupWidget.routeName,
          path: SignupWidget.routePath,
          builder: (context, params) => SignupWidget(),
        ),
        FFRoute(
          name: SubscriptionPlansWidget.routeName,
          path: SubscriptionPlansWidget.routePath,
          requireAuth: true,
          builder: (context, params) => SubscriptionPlansWidget(),
        ),
        FFRoute(
          name: ActivityEditorWidget.routeName,
          path: ActivityEditorWidget.routePath,
          requireAuth: true,
          builder: (context, params) => ActivityEditorWidget(
            listRef: params.getParam(
              'listRef',
              ParamType.DocumentReference,
              isList: false,
              collectionNamePath: ['users', 'packingLists'],
            ),
          ),
        ),
        FFRoute(
          name: ActivitiesWidget.routeName,
          path: ActivitiesWidget.routePath,
          requireAuth: true,
          builder: (context, params) => ActivitiesWidget(
            tabSlideOffset: params.getParam(
              'tabSlideOffset',
              ParamType.double,
            ),
            tabHandoff: params.getParam(
              'tabHandoff',
              ParamType.String,
            ),
            embedInTabShell: params.getParam(
              'embedInTabShell',
              ParamType.bool,
            ),
          ),
        ),
        FFRoute(
          name: TemplateEditorWidget.routeName,
          path: TemplateEditorWidget.routePath,
          requireAuth: true,
          builder: (context, params) => TemplateEditorWidget(
            templateRef: params.getParam(
              'templateRef',
              ParamType.DocumentReference,
              isList: false,
              collectionNamePath: ['users', 'checklistTemplates'],
            ),
            startName: params.getParam(
              'startName',
              ParamType.String,
            ),
            startActivity: params.getParam(
              'startActivity',
              ParamType.String,
            ),
            startStarter: params.getParam(
              'startStarter',
              ParamType.String,
            ),
            startItems: params.getParam<PackItemStruct>(
              'startItems',
              ParamType.DataStruct,
              isList: true,
              structBuilder: PackItemStruct.fromSerializableMap,
            ),
            calendarAi: params.getParam(
              'calendarAi',
              ParamType.JSON,
            ),
            calendarPrompt: params.getParam(
              'calendarPrompt',
              ParamType.bool,
            ),
            calendarActivityMode: params.getParam(
              'calendarActivityMode',
              ParamType.bool,
            ),
            startAiExtras: params.getParam<PackItemStruct>(
              'startAiExtras',
              ParamType.DataStruct,
              isList: true,
              structBuilder: PackItemStruct.fromSerializableMap,
            ),
            startFromAiDraft: params.getParam(
              'startFromAiDraft',
              ParamType.bool,
            ),
          ),
        ),
        FFRoute(
          name: ConnectionsWidget.routeName,
          path: ConnectionsWidget.routePath,
          requireAuth: true,
          builder: (context, params) => ConnectionsWidget(
            embedInTabShell: params.getParam(
              'embedInTabShell',
              ParamType.bool,
            ),
          ),
        ),
        FFRoute(
          name: TemplatesWidget.routeName,
          path: TemplatesWidget.routePath,
          requireAuth: true,
          builder: (context, params) => TemplatesWidget(),
        ),
        FFRoute(
          name: MyActivitiesWidget.routeName,
          path: MyActivitiesWidget.routePath,
          requireAuth: true,
          builder: (context, params) => MyActivitiesWidget(),
        ),
        FFRoute(
          name: PackingListWidget.routeName,
          path: PackingListWidget.routePath,
          requireAuth: true,
          builder: (context, params) => PackingListWidget(
            listRef: params.getParam(
              'listRef',
              ParamType.DocumentReference,
              isList: false,
              collectionNamePath: ['users', 'packingLists'],
            ),
          ),
        ),
        FFRoute(
          name: ProfileSetupInfoWidget.routeName,
          path: ProfileSetupInfoWidget.routePath,
          requireAuth: true,
          builder: (context, params) => ProfileSetupInfoWidget(),
        ),
        FFRoute(
          name: ChecklistRunWidget.routeName,
          path: ChecklistRunWidget.routePath,
          requireAuth: true,
          builder: (context, params) => ChecklistRunWidget(
            templateRef: params.getParam(
              'templateRef',
              ParamType.DocumentReference,
              isList: false,
              collectionNamePath: ['users', 'checklistTemplates'],
            ),
            runName: params.getParam(
              'runName',
              ParamType.String,
            ),
            runActivity: params.getParam(
              'runActivity',
              ParamType.String,
            ),
            runStarter: params.getParam(
              'runStarter',
              ParamType.String,
            ),
            runItems: params.getParam<PackItemStruct>(
              'runItems',
              ParamType.DataStruct,
              isList: true,
              structBuilder: PackItemStruct.fromSerializableMap,
            ),
          ),
        ),
        FFRoute(
          name: HistoryPageWidget.routeName,
          path: HistoryPageWidget.routePath,
          requireAuth: true,
          builder: (context, params) => HistoryPageWidget(),
        ),
        FFRoute(
          name: RemindersPageWidget.routeName,
          path: RemindersPageWidget.routePath,
          requireAuth: true,
          builder: (context, params) => RemindersPageWidget(
            tabSlideOffset: params.getParam(
              'tabSlideOffset',
              ParamType.double,
            ),
            tabHandoff: params.getParam(
              'tabHandoff',
              ParamType.String,
            ),
            embedInTabShell: params.getParam(
              'embedInTabShell',
              ParamType.bool,
            ),
          ),
        ),
        FFRoute(
          name: EditpageWidget.routeName,
          path: EditpageWidget.routePath,
          requireAuth: true,
          builder: (context, params) => EditpageWidget(),
        ),
        FFRoute(
          name: SettingsWidget.routeName,
          path: SettingsWidget.routePath,
          requireAuth: true,
          builder: (context, params) => SettingsWidget(),
        ),
        FFRoute(
          name: PackReadyAiConfirmationWidget.routeName,
          path: PackReadyAiConfirmationWidget.routePath,
          requireAuth: true,
          builder: (context, params) => PackReadyAiConfirmationWidget(
            plan: params.getParam(
              'plan',
              ParamType.DataStruct,
              isList: false,
              structBuilder: PackReadyAiPlanStruct.fromSerializableMap,
            ),
          ),
        ),
        FFRoute(
          name: CalendarWidget.routeName,
          path: CalendarWidget.routePath,
          requireAuth: true,
          builder: (context, params) => CalendarWidget(
            embedInTabShell: params.getParam(
              'embedInTabShell',
              ParamType.bool,
            ),
          ),
        ),
        FFRoute(
          name: PackReadyAiWidget.routeName,
          path: PackReadyAiWidget.routePath,
          requireAuth: true,
          builder: (context, params) => PackReadyAiWidget(
            embedInTabShell: params.getParam(
              'embedInTabShell',
              ParamType.bool,
            ),
          ),
        ),
        FFRoute(
          name: LoginWidget.routeName,
          path: LoginWidget.routePath,
          builder: (context, params) => LoginWidget(),
        ),
        FFRoute(
          name: ProfileWidget.routeName,
          path: ProfileWidget.routePath,
          requireAuth: true,
          builder: (context, params) => ProfileWidget(
            tabSlideOffset: params.getParam(
              'tabSlideOffset',
              ParamType.double,
            ),
            tabHandoff: params.getParam(
              'tabHandoff',
              ParamType.String,
            ),
          ),
        ),
        FFRoute(
          name: TestpageWidget.routeName,
          path: TestpageWidget.routePath,
          builder: (context, params) => TestpageWidget(),
        ),
        FFRoute(
          name: MainscreenWidget.routeName,
          path: MainscreenWidget.routePath,
          requireAuth: true,
          builder: (context, params) => MainscreenWidget(
            tabSlideOffset: params.getParam(
              'tabSlideOffset',
              ParamType.double,
            ),
            tabHandoff: params.getParam(
              'tabHandoff',
              ParamType.String,
            ),
            embedHome: params.getParam(
              'embedHome',
              ParamType.bool,
            ),
          ),
        ),
        FFRoute(
          name: HelpPageWidget.routeName,
          path: HelpPageWidget.routePath,
          builder: (context, params) => HelpPageWidget(),
        ),
        FFRoute(
          name: HelpGettingStartedWidget.routeName,
          path: HelpGettingStartedWidget.routePath,
          builder: (context, params) => HelpGettingStartedWidget(),
        ),
        FFRoute(
          name: HelpPackingListsWidget.routeName,
          path: HelpPackingListsWidget.routePath,
          builder: (context, params) => HelpPackingListsWidget(
            articleTitle: params.getParam(
              'articleTitle',
              ParamType.String,
            ),
            articleDescription: params.getParam(
              'articleDescription',
              ParamType.String,
            ),
            articleContent: params.getParam(
              'articleContent',
              ParamType.String,
            ),
          ),
        ),
        FFRoute(
          name: HelpSmartFeaturesWidget.routeName,
          path: HelpSmartFeaturesWidget.routePath,
          builder: (context, params) => HelpSmartFeaturesWidget(
            articleTitle: params.getParam(
              'articleTitle',
              ParamType.String,
            ),
            articleDescription: params.getParam(
              'articleDescription',
              ParamType.String,
            ),
            articleContent: params.getParam(
              'articleContent',
              ParamType.String,
            ),
          ),
        ),
        FFRoute(
          name: HelpPackingHistoryWidget.routeName,
          path: HelpPackingHistoryWidget.routePath,
          builder: (context, params) => HelpPackingHistoryWidget(
            articleTitle: params.getParam(
              'articleTitle',
              ParamType.String,
            ),
            articleDescription: params.getParam(
              'articleDescription',
              ParamType.String,
            ),
            articleContent: params.getParam(
              'articleContent',
              ParamType.String,
            ),
          ),
        )
      ].map((r) => r.toRoute(appStateNotifier)).toList(),
    );

extension NavParamExtensions on Map<String, String?> {
  Map<String, String> get withoutNulls => Map.fromEntries(
        entries
            .where((e) => e.value != null)
            .map((e) => MapEntry(e.key, e.value!)),
      );
}

extension NavigationExtensions on BuildContext {
  void goNamedAuth(
    String name,
    bool mounted, {
    Map<String, String> pathParameters = const <String, String>{},
    Map<String, String> queryParameters = const <String, String>{},
    Object? extra,
    bool ignoreRedirect = false,
  }) =>
      !mounted || GoRouter.of(this).shouldRedirect(ignoreRedirect)
          ? null
          : goNamed(
              name,
              pathParameters: pathParameters,
              queryParameters: queryParameters,
              extra: extra,
            );

  void pushNamedAuth(
    String name,
    bool mounted, {
    Map<String, String> pathParameters = const <String, String>{},
    Map<String, String> queryParameters = const <String, String>{},
    Object? extra,
    bool ignoreRedirect = false,
  }) =>
      !mounted || GoRouter.of(this).shouldRedirect(ignoreRedirect)
          ? null
          : pushNamed(
              name,
              pathParameters: pathParameters,
              queryParameters: queryParameters,
              extra: extra,
            );

  void safePop() {
    // If there is only one route on the stack, navigate to the initial
    // page instead of popping.
    if (canPop()) {
      pop();
    } else {
      go('/');
    }
  }
}

extension GoRouterExtensions on GoRouter {
  AppStateNotifier get appState => AppStateNotifier.instance;
  void prepareAuthEvent([bool ignoreRedirect = false]) =>
      appState.hasRedirect() && !ignoreRedirect
          ? null
          : appState.updateNotifyOnAuthChange(false);
  bool shouldRedirect(bool ignoreRedirect) =>
      !ignoreRedirect && appState.hasRedirect();
  void clearRedirectLocation() => appState.clearRedirectLocation();
  void setRedirectLocationIfUnset(String location) =>
      appState.updateNotifyOnAuthChange(false);
}

extension _GoRouterStateExtensions on GoRouterState {
  Map<String, dynamic> get extraMap =>
      extra != null ? extra as Map<String, dynamic> : {};
  Map<String, dynamic> get allParams => <String, dynamic>{}
    ..addAll(pathParameters)
    ..addAll(uri.queryParameters)
    ..addAll(extraMap);
  TransitionInfo get transitionInfo => extraMap.containsKey(kTransitionInfoKey)
      ? extraMap[kTransitionInfoKey] as TransitionInfo
      : TransitionInfo.appDefault();
}

class FFParameters {
  FFParameters(this.state, [this.asyncParams = const {}]);

  final GoRouterState state;
  final Map<String, Future<dynamic> Function(String)> asyncParams;

  Map<String, dynamic> futureParamValues = {};

  // Parameters are empty if the params map is empty or if the only parameter
  // present is the special extra parameter reserved for the transition info.
  bool get isEmpty =>
      state.allParams.isEmpty ||
      (state.allParams.length == 1 &&
          state.extraMap.containsKey(kTransitionInfoKey));
  bool isAsyncParam(MapEntry<String, dynamic> param) =>
      asyncParams.containsKey(param.key) && param.value is String;
  bool get hasFutures => state.allParams.entries.any(isAsyncParam);
  Future<bool> completeFutures() => Future.wait(
        state.allParams.entries.where(isAsyncParam).map(
          (param) async {
            final doc = await asyncParams[param.key]!(param.value)
                .onError((_, __) => null);
            if (doc != null) {
              futureParamValues[param.key] = doc;
              return true;
            }
            return false;
          },
        ),
      ).onError((_, __) => [false]).then((v) => v.every((e) => e));

  dynamic getParam<T>(
    String paramName,
    ParamType type, {
    bool isList = false,
    List<String>? collectionNamePath,
    StructBuilder<T>? structBuilder,
  }) {
    if (futureParamValues.containsKey(paramName)) {
      return futureParamValues[paramName];
    }
    if (!state.allParams.containsKey(paramName)) {
      return null;
    }
    final param = state.allParams[paramName];
    // Got parameter from `extras`, so just directly return it.
    if (param is! String) {
      return param;
    }
    // Return serialized value.
    return deserializeParam<T>(
      param,
      type,
      isList,
      collectionNamePath: collectionNamePath,
      structBuilder: structBuilder,
    );
  }
}

class FFRoute {
  const FFRoute({
    required this.name,
    required this.path,
    required this.builder,
    this.requireAuth = false,
    this.asyncParams = const {},
    this.routes = const [],
  });

  final String name;
  final String path;
  final bool requireAuth;
  final Map<String, Future<dynamic> Function(String)> asyncParams;
  final Widget Function(BuildContext, FFParameters) builder;
  final List<GoRoute> routes;

  GoRoute toRoute(AppStateNotifier appStateNotifier) => GoRoute(
        name: name,
        path: path,
        redirect: (context, state) {
          if (appStateNotifier.shouldRedirect) {
            final redirectLocation = appStateNotifier.getRedirectLocation();
            appStateNotifier.clearRedirectLocation();
            return redirectLocation;
          }

          if (requireAuth && !appStateNotifier.loggedIn) {
            appStateNotifier.setRedirectLocationIfUnset(state.uri.toString());
            return '/login';
          }
          return null;
        },
        pageBuilder: (context, state) {
          fixStatusBarOniOS16AndBelow(context);
          final ffParams = FFParameters(state, asyncParams);
          final page = ffParams.hasFutures
              ? FutureBuilder(
                  future: ffParams.completeFutures(),
                  builder: (context, _) => builder(context, ffParams),
                )
              : builder(context, ffParams);
          final child = appStateNotifier.loading
              ? Center(
                  child: SizedBox(
                    width: 50.0,
                    height: 50.0,
                    child: CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(
                        FlutterFlowTheme.of(context).primary,
                      ),
                    ),
                  ),
                )
              : PushNotificationsHandler(child: page);

          final transitionInfo = state.transitionInfo;
          return transitionInfo.hasTransition
              ? CustomTransitionPage(
                  key: state.pageKey,
                  name: state.name,
                  child: child,
                  transitionDuration: transitionInfo.duration,
                  transitionsBuilder:
                      (context, animation, secondaryAnimation, child) =>
                          PageTransition(
                    type: transitionInfo.transitionType,
                    duration: transitionInfo.duration,
                    reverseDuration: transitionInfo.duration,
                    alignment: transitionInfo.alignment,
                    curve: transitionInfo.transitionType ==
                            PageTransitionType.scale
                        ? const Interval(0.0, 0.5)
                        : Curves.linear,
                    child: child,
                  ).buildTransitions(
                    context,
                    animation,
                    secondaryAnimation,
                    child,
                  ),
                )
              : MaterialPage(
                  key: state.pageKey, name: state.name, child: child);
        },
        routes: routes,
      );
}

class TransitionInfo {
  const TransitionInfo({
    required this.hasTransition,
    this.transitionType = PageTransitionType.fade,
    this.duration = const Duration(milliseconds: 300),
    this.alignment,
  });

  final bool hasTransition;
  final PageTransitionType transitionType;
  final Duration duration;
  final Alignment? alignment;

  static TransitionInfo appDefault() => TransitionInfo(hasTransition: false);
}

class RootPageContext {
  const RootPageContext(this.isRootPage, [this.errorRoute]);
  final bool isRootPage;
  final String? errorRoute;

  static bool isInactiveRootPage(BuildContext context) {
    final rootPageContext = context.read<RootPageContext?>();
    final isRootPage = rootPageContext?.isRootPage ?? false;
    final location = GoRouterState.of(context).uri.toString();
    return isRootPage &&
        location != '/' &&
        location != rootPageContext?.errorRoute;
  }

  static Widget wrap(Widget child, {String? errorRoute}) => Provider.value(
        value: RootPageContext(true, errorRoute),
        child: child,
      );
}

extension GoRouterLocationExtension on GoRouter {
  String getCurrentLocation() {
    final RouteMatch lastMatch = routerDelegate.currentConfiguration.last;
    final RouteMatchList matchList = lastMatch is ImperativeRouteMatch
        ? lastMatch.matches
        : routerDelegate.currentConfiguration;
    return matchList.uri.toString();
  }
}
