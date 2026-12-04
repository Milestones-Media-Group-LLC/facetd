import 'package:jaspr/server.dart';
import 'package:mfe_ui_jaspr/mfe_ui_jaspr.dart';

import 'launchpad_jaspr_app.dart';

void main() {
  Jaspr.initializeApp();
  runApp(
    Document(
      title: 'Launchpad',
      head: <Component>[mfeUiStyleElement()],
      body: const LaunchpadJasprApp(),
    ),
  );
}
