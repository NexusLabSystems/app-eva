import 'package:flutter/widgets.dart';
import '../models/app_user_profile.dart';

class SessionScope extends InheritedWidget {
  final AppUserProfile profile;

  const SessionScope({
    super.key,
    required this.profile,
    required Widget child,
  }) : super(child: child);

  static AppUserProfile of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<SessionScope>();
    if (scope == null) {
      throw StateError('SessionScope não encontrado na árvore de widgets.');
    }
    return scope.profile;
  }

  @override
  bool updateShouldNotify(SessionScope oldWidget) => oldWidget.profile != profile;
}
