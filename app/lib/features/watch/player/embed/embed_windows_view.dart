import 'dart:convert';

import 'package:flutter/widgets.dart';

import '../../../../platform/desktop/served_web_view.dart';
import '../../../../platform/plan_guard.dart';
import 'embed_event.dart';
import 'embed_link.dart';
import 'embed_web_view.dart';

const embedAddress = '$embedOrigin/putar';

String guardedScript(EmbedPage page) =>
    'if (${jsonEncode(page.allowedHosts)}.includes(location.hostname)) '
    '{\n${page.frameScript}\n}';

bool embedAllows(EmbedPage page, Uri target) => page.allowedHosts.any(
  (host) => navigationAllowed(target: target, allowedHost: host),
);

class EmbedWindowsView extends StatelessWidget {
  const EmbedWindowsView({super.key, required this.page, required this.link});

  final EmbedPage page;
  final EmbedLink link;

  @override
  Widget build(BuildContext context) => ServedWebView(
    address: embedAddress,
    html: page.html,
    frameScript: guardedScript(page),
    allows: (target) => embedAllows(page, target),
    handlers: {
      'embed': (arguments) {
        final event = embedEventOf(arguments);
        if (event != null) link.onEvent(event);
      },
    },
    onLoaded: link.attach,
    onBroken: link.onBroken,
  );
}
