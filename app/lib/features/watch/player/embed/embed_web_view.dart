import 'dart:collection';

import 'package:flutter/widgets.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

import '../../../../platform/device_kind.dart';
import '../../../../platform/plan_guard.dart';
import 'embed_event.dart';
import 'embed_link.dart';
import 'embed_windows_view.dart';

const embedOrigin = 'https://app.kolektaku.mobile';

typedef EmbedPage = ({
  String html,
  List<String> allowedHosts,
  String frameScript,
});

typedef EmbedSurface = Widget Function(EmbedPage page, EmbedLink link);

Widget embedWebView(EmbedPage page, EmbedLink link) => onWindows
    ? EmbedWindowsView(page: page, link: link)
    : EmbedWebView(page: page, link: link);

class EmbedWebView extends StatefulWidget {
  const EmbedWebView({super.key, required this.page, required this.link});

  final EmbedPage page;
  final EmbedLink link;

  @override
  State<EmbedWebView> createState() => _EmbedWebViewState();
}

class _EmbedWebViewState extends State<EmbedWebView> {
  late final AppLifecycleListener _lifecycle = AppLifecycleListener(
    onHide: () => widget.link.pause(),
  );

  @override
  void initState() {
    super.initState();
    _lifecycle;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<NavigationActionPolicy> _navigate(NavigationAction action) async {
    final target = action.request.url?.uriValue;
    final allowed =
        target != null &&
        !action.isForMainFrame &&
        widget.page.allowedHosts.any(
          (host) => navigationAllowed(target: target, allowedHost: host),
        );
    return allowed
        ? NavigationActionPolicy.ALLOW
        : NavigationActionPolicy.CANCEL;
  }

  @override
  Widget build(BuildContext context) {
    return InAppWebView(
      initialData: InAppWebViewInitialData(
        data: widget.page.html,
        baseUrl: WebUri(embedOrigin),
        historyUrl: WebUri(embedOrigin),
      ),
      initialUserScripts: UnmodifiableListView([
        UserScript(
          source: widget.page.frameScript,
          injectionTime: UserScriptInjectionTime.AT_DOCUMENT_START,
          forMainFrameOnly: false,
          allowedOriginRules: {
            for (final host in widget.page.allowedHosts) 'https://$host',
          },
        ),
      ]),
      initialSettings: InAppWebViewSettings(
        javaScriptEnabled: true,
        domStorageEnabled: true,
        mediaPlaybackRequiresUserGesture: false,
        allowsInlineMediaPlayback: true,
        supportMultipleWindows: false,
        javaScriptCanOpenWindowsAutomatically: false,
        transparentBackground: true,
        mixedContentMode: MixedContentMode.MIXED_CONTENT_NEVER_ALLOW,
      ),
      onWebViewCreated: (controller) => controller.addJavaScriptHandler(
        handlerName: 'embed',
        callback: (arguments) {
          final event = embedEventOf(arguments);
          if (event != null) widget.link.onEvent(event);
          return null;
        },
      ),
      onLoadStop: (controller, _) => widget.link.attach(
        (script) async => controller.evaluateJavascript(source: script),
      ),
      shouldOverrideUrlLoading: (_, action) => _navigate(action),
      onCreateWindow: (_, action) async => false,
      onPermissionRequest: (_, request) async => PermissionResponse(
        resources: request.resources,
        action: PermissionResponseAction.DENY,
      ),
      onRenderProcessGone: (_, detail) => widget.link.onBroken(),
    );
  }
}
