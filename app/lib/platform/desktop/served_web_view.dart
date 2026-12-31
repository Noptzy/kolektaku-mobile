import 'dart:async';
import 'dart:collection';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

import '../web_environment.dart';
import 'page_voice.dart';
import 'quiet_page.dart';

const _lastFrames = Duration(milliseconds: 350);

typedef PageScript = Future<Object?> Function(String script);

typedef HandlerCall = void Function(List<Object?> arguments);

class ServedWebView extends StatefulWidget {
  const ServedWebView({
    super.key,
    required this.address,
    required this.html,
    required this.allows,
    this.frameScript,
    this.handlers = const {},
    this.onLoaded,
    this.onBroken,
  });

  final String address;
  final String html;
  final bool Function(Uri target) allows;
  final String? frameScript;
  final Map<String, HandlerCall> handlers;
  final void Function(PageScript run)? onLoaded;
  final VoidCallback? onBroken;

  @override
  State<ServedWebView> createState() => _ServedWebViewState();
}

class _ServedWebViewState extends State<ServedWebView> {
  final PageVoice _voice = PageVoice();
  final InAppWebViewKeepAlive _kept = InAppWebViewKeepAlive();
  final Completer<void> _created = Completer();
  WebViewEnvironment? _environment;

  @override
  void initState() {
    super.initState();
    _prepare();
  }

  Future<void> _prepare() async {
    try {
      final ready = await webEnvironment();
      if (mounted) setState(() => _environment = ready);
    } on Object {
      if (mounted) widget.onBroken?.call();
    }
  }

  void _arrived() {
    if (!_created.isCompleted) _created.complete();
  }

  Future<void> _retire() async {
    await _created.future;
    await Future<void>.delayed(_lastFrames);
    await InAppWebViewController.disposeKeepAlive(_kept);
  }

  @override
  void dispose() {
    if (_environment != null) unawaited(_retire());
    super.dispose();
  }

  void _hear(ConsoleMessage message) {
    final call = _voice.hear(message.message);
    if (call == null || !mounted) return;
    widget.handlers[call.name]?.call(call.arguments);
  }

  Future<WebResourceResponse?> _serve(WebResourceRequest request) async {
    if ('${request.url}' != widget.address) return null;
    return WebResourceResponse(
      contentType: 'text/html',
      contentEncoding: 'utf-8',
      statusCode: 200,
      reasonPhrase: 'OK',
      headers: const {'Content-Type': 'text/html; charset=utf-8'},
      data: utf8.encode(_voice.dress(widget.html)),
    );
  }

  Future<NavigationActionPolicy> _navigate(NavigationAction action) async {
    final target = action.request.url?.uriValue;
    final own = action.isForMainFrame && '$target' == widget.address;
    final inner =
        target != null && !action.isForMainFrame && widget.allows(target);
    return own || inner
        ? NavigationActionPolicy.ALLOW
        : NavigationActionPolicy.CANCEL;
  }

  @override
  Widget build(BuildContext context) {
    final environment = _environment;
    if (environment == null) return const SizedBox.expand();
    final script = widget.frameScript;
    return InAppWebView(
      webViewEnvironment: environment,
      keepAlive: _kept,
      onWebViewCreated: (_) => _arrived(),
      initialUrlRequest: URLRequest(url: WebUri(widget.address)),
      initialUserScripts: UnmodifiableListView([
        for (final source in [quietPage, ?script])
          UserScript(
            source: source,
            injectionTime: UserScriptInjectionTime.AT_DOCUMENT_START,
            forMainFrameOnly: false,
          ),
      ]),
      initialSettings: InAppWebViewSettings(
        javaScriptEnabled: true,
        mediaPlaybackRequiresUserGesture: false,
        transparentBackground: true,
        javaScriptCanOpenWindowsAutomatically: false,
        useShouldInterceptRequest: true,
        useShouldOverrideUrlLoading: true,
      ),
      shouldInterceptRequest: (_, request) => _serve(request),
      shouldOverrideUrlLoading: (_, action) => _navigate(action),
      onConsoleMessage: (_, message) => _hear(message),
      onLoadStop: (controller, _) => widget.onLoaded?.call(
        (script) async => controller.evaluateJavascript(source: script),
      ),
      onCreateWindow: (_, action) async => false,
      onPermissionRequest: (_, request) async => PermissionResponse(
        resources: request.resources,
        action: PermissionResponseAction.DENY,
      ),
      onRenderProcessGone: (_, detail) => widget.onBroken?.call(),
    );
  }
}
