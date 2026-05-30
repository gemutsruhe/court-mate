import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'src/app/court_mate_app.dart';

void main() {
  runApp(const ProviderScope(child: CourtMateApp()));
}
