import 'services.dart';
import 'study_controller.dart';

class OpenedApp {
  const OpenedApp({required this.controller, required this.services});

  final StudyController controller;
  final AppServices services;
}
