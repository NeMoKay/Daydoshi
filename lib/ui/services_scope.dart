import 'package:material_ui/material_ui.dart';

import '../app/services.dart';

class ServicesScope extends InheritedWidget {
  const ServicesScope({
    super.key,
    required this.services,
    required super.child,
  });

  final AppServices services;

  static AppServices of(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<ServicesScope>()!
        .services;
  }

  @override
  bool updateShouldNotify(ServicesScope previous) {
    return previous.services != services;
  }
}
