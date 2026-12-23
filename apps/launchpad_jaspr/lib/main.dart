import 'package:jaspr/server.dart';
import 'package:facetd_ui_jaspr/facetd_ui_jaspr.dart';

import 'launchpad_jaspr_app.dart';

void main() {
  Jaspr.initializeApp();
  runApp(
    Document(
      lang: 'en',
      title: 'Launchpad',
      head: <Component>[facetdUiStyleElement()],
      body: const LaunchpadJasprApp(),
    ),
  );
}
