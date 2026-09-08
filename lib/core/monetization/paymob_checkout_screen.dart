import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:liste/core/monetization/paymob_service.dart';
import 'package:liste/core/utils/app_colors.dart';
import 'package:liste/core/utils/app_texts.dart';
import 'package:liste/screens/listener_flow/user_home_tab/presentation/screens/widgets/home_page_theme.dart';

class PaymobCheckoutResult {
  const PaymobCheckoutResult({
    required this.paid,
    this.sawReturn = false,
    this.transactionId,
    this.reason,
  });

  final bool paid;
  final bool sawReturn;
  final String? transactionId;
  final String? reason;
}

class PaymobCheckoutScreen extends StatefulWidget {
  const PaymobCheckoutScreen({
    super.key,
    required this.session,
  });

  final PaymobCheckoutSession session;

  @override
  State<PaymobCheckoutScreen> createState() => _PaymobCheckoutScreenState();
}

class _PaymobCheckoutScreenState extends State<PaymobCheckoutScreen> {
  static const _bridge = 'PaymobBridge';
  static const _probeJs = '''
    (function() {
      try {
        const iframes = Array.from(document.querySelectorAll('iframe')).map(function(f) {
          return f.src || '';
        });
        const body = (document.body && document.body.innerText) ? document.body.innerText.slice(0, 400) : '';
        return JSON.stringify({
          href: location.href,
          title: document.title || '',
          body: body,
          iframes: iframes
        });
      } catch (e) {
        return JSON.stringify({ href: location.href, title: String(e), body: '', iframes: [] });
      }
    })();
  ''';

  double _progress = 0;
  bool _finished = false;
  Timer? _poll;
  Timer? _probe;
  String? _transactionId;
  String? _reason;
  bool _sawReturn = false;
  bool _paidHint = false;
  bool _paymentInFlight = false;
  bool _loggedAcs = false;
  String? _lastProbeKey;

  @override
  void initState() {
    super.initState();
    paymobLog('checkout open ${widget.session.checkoutUrl}');
  }

  bool _isPaymentActivity(Uri uri) {
    final value = uri.toString().toLowerCase();
    return value.contains('/payments/pay') ||
        value.contains('mpgs_secure') ||
        value.contains('get_acs_page') ||
        value.contains('3dsecure') ||
        value.contains('/acs') ||
        PaymobService.checkoutOutcome(uri) != null;
  }

  bool _isNoiseUrl(Uri uri) {
    final value = uri.toString().toLowerCase();
    return value.contains('fonts.googleapis') ||
        value.contains('google-analytics') ||
        value.contains('googletagmanager') ||
        value.contains('g/collect') ||
        value.contains('favicon') ||
        value == 'about:blank';
  }

  void _markPaymentInFlight([String? why]) {
    if (_paymentInFlight || _finished) return;
    _paymentInFlight = true;
    paymobLog('payment in flight${why == null ? '' : ' $why'}');
    _poll?.cancel();
    _poll = Timer.periodic(const Duration(seconds: 8), (_) {
      unawaited(_pollPaid());
    });
    unawaited(_pollPaid());
  }

  @override
  void dispose() {
    _poll?.cancel();
    _probe?.cancel();
    super.dispose();
  }

  void _finish({required bool paid, String? reason}) {
    if (!mounted || _finished) return;
    _finished = true;
    _poll?.cancel();
    _probe?.cancel();
    final resolved = reason ?? _reason;
    paymobLog(
      'checkout close paid=$paid sawReturn=$_sawReturn txn=$_transactionId reason=$resolved',
    );
    Navigator.of(context).pop(
      PaymobCheckoutResult(
        paid: paid,
        sawReturn: _sawReturn,
        transactionId: _transactionId,
        reason: resolved,
      ),
    );
  }

  void _handleUri(Uri? uri, {String? source}) {
    if (uri == null || _finished) return;
    if (_isNoiseUrl(uri)) return;
    if (_isPaymentActivity(uri)) {
      _markPaymentInFlight(source);
    }
    final outcome = PaymobService.checkoutOutcome(uri);
    final reason = PaymobService.failureReasonFrom(uri);
    final txn = PaymobService.transactionIdFrom(uri);
    if (txn != null) _transactionId = txn;
    if (reason != null && outcome != null) _reason = reason;
    if (outcome == null) return;
    paymobLog('url [$source] $uri outcome=$outcome reason=$reason');
    _sawReturn = true;
    if (outcome == 'success') {
      _paidHint = true;
      _finish(paid: true, reason: reason);
      return;
    }
    _reason = reason ?? 'Paymob success=false';
    if (source == 'resource') return;
    _finish(paid: false, reason: _reason);
  }

  void _handlePageSnapshot(Map<String, dynamic> snapshot) {
    if (_finished) return;
    final href = (snapshot['href'] ?? '').toString();
    final title = (snapshot['title'] ?? '').toString();
    final body = (snapshot['body'] ?? '').toString();
    final iframes = (snapshot['iframes'] as List?) ?? const [];
    final iframeSrcs = iframes
        .map((raw) => raw.toString())
        .where((src) => src.isNotEmpty)
        .toList();
    final combined = '$title\n$body';
    final paidText = combined.contains('تم الدفع') ||
        combined.toLowerCase().contains('payment complete');
    final unpaidText = combined.contains('لم يكتمل الدفع') ||
        combined.toLowerCase().contains('payment not completed');
    final key = '$href|$title|${iframeSrcs.join(',')}|$paidText|$unpaidText';
    if (key == _lastProbeKey) return;
    _lastProbeKey = key;

    var sawAcs = false;
    for (final src in iframeSrcs) {
      final uri = Uri.tryParse(src);
      if (uri == null) continue;
      if (_isPaymentActivity(uri)) {
        sawAcs = true;
        _markPaymentInFlight('3ds-iframe');
      }
    }
    if (sawAcs && !_loggedAcs) {
      _loggedAcs = true;
      paymobLog('3ds iframe detected');
    }

    _handleUri(Uri.tryParse(href), source: 'page');
    for (final src in iframeSrcs) {
      _handleUri(Uri.tryParse(src), source: 'iframe');
    }
    if (paidText) {
      _sawReturn = true;
      _paidHint = true;
      _finish(paid: true, reason: _reason ?? title);
      return;
    }
    if (unpaidText) {
      _sawReturn = true;
      _reason ??= combined.replaceAll('\n', ' ').trim();
      paymobLog('return page says unpaid', _reason);
    }
  }

  Future<void> _probePage(InAppWebViewController controller) async {
    if (_finished) return;
    try {
      final raw = await controller.evaluateJavascript(source: _probeJs);
      final map = _decodeMap(raw);
      if (map != null) _handlePageSnapshot(map);
    } catch (e) {
      paymobLog('probe failed', e);
    }
  }

  Map<String, dynamic>? _decodeMap(dynamic raw) {
    if (raw == null) return null;
    if (raw is Map) return Map<String, dynamic>.from(raw);
    var text = raw.toString().trim();
    if (text.isEmpty || text == 'null') return null;
    try {
      dynamic decoded = jsonDecode(text);
      if (decoded is String) decoded = jsonDecode(decoded);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (e) {
      paymobLog('probe json failed', '$e $text');
    }
    return null;
  }

  Future<void> _pollPaid() async {
    if (_finished) return;
    try {
      final result = await PaymobService.confirm(
        specialReference: widget.session.specialReference,
        intentionId: widget.session.intentionId,
        clientSecret: widget.session.clientSecret,
        transactionId: _transactionId,
        productId: widget.session.productId,
      );
      if (result.reason != null && result.reason!.trim().isNotEmpty) {
        _reason = result.reason;
      }
      if (result.isPremium) {
        _paidHint = true;
        _finish(paid: true, reason: result.reason);
      }
    } catch (e) {
      paymobLog('poll confirm failed', e);
    }
  }

  NavigationActionPolicy _navPolicy(Uri? uri) {
    _handleUri(uri, source: 'nav');
    if (_finished) return NavigationActionPolicy.CANCEL;
    return NavigationActionPolicy.ALLOW;
  }

  InAppWebViewSettings get _checkoutSettings => InAppWebViewSettings(
        javaScriptEnabled: true,
        useShouldOverrideUrlLoading: true,
        useOnLoadResource: true,
        mediaPlaybackRequiresUserGesture: false,
        allowsInlineMediaPlayback: true,
        thirdPartyCookiesEnabled: true,
        domStorageEnabled: true,
        mixedContentMode: MixedContentMode.MIXED_CONTENT_ALWAYS_ALLOW,
        supportMultipleWindows: true,
        javaScriptCanOpenWindowsAutomatically: true,
        iframeAllow: 'payment *; publickey-credentials-get *',
        iframeAllowFullscreen: true,
        useHybridComposition: true,
      );

  void _openBankWindow(CreateWindowAction action) {
    if (!mounted) return;
    _markPaymentInFlight('3ds-window');
    paymobLog('3ds windowId=${action.windowId} url=${action.request.url}');
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black54,
      pageBuilder: (dialogContext, _, __) {
        return Theme(
          data: HomePageTheme.pageTheme(dialogContext),
          child: Scaffold(
            backgroundColor: HomePageTheme.canvas,
            appBar: AppBar(
              backgroundColor: HomePageTheme.surface,
              elevation: 0,
              title: const Text('تأكيد البنك'),
              leading: IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: () => Navigator.of(dialogContext).pop(),
              ),
            ),
            body: InAppWebView(
              windowId: action.windowId,
              initialSettings: _checkoutSettings,
              onCloseWindow: (_) {
                if (dialogContext.mounted) {
                  Navigator.of(dialogContext).pop();
                }
              },
              onCreateWindow: (controller, nested) async {
                _openBankWindow(nested);
                return true;
              },
              onLoadStart: (controller, url) {
                _handleUri(url, source: '3ds-start');
              },
              onLoadStop: (controller, url) {
                _handleUri(url, source: '3ds-stop');
              },
              onReceivedError: (controller, request, error) {
                paymobLog(
                  '3ds error ${error.description} url=${request.url}',
                );
              },
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: HomePageTheme.pageTheme(context),
      child: Scaffold(
        backgroundColor: HomePageTheme.canvas,
        appBar: AppBar(
          backgroundColor: HomePageTheme.surface,
          elevation: 0,
          title: Text(AppTexts.premiumPaymobCheckout),
          leading: IconButton(
            icon: const Icon(Icons.close_rounded),
            onPressed: () => _finish(
              paid: _paidHint,
              reason: _reason ?? 'user_closed_checkout',
            ),
          ),
        ),
        body: Column(
          children: [
            if (_progress < 1)
              LinearProgressIndicator(
                value: _progress <= 0 ? null : _progress,
                minHeight: 2,
                color: AppColors.amberTwo,
                backgroundColor: HomePageTheme.hairline,
              ),
            Expanded(
              child: InAppWebView(
                initialUrlRequest: URLRequest(
                  url: WebUri(widget.session.checkoutUrl),
                ),
                initialSettings: _checkoutSettings,
                onWebViewCreated: (controller) {
                  controller.addJavaScriptHandler(
                    handlerName: _bridge,
                    callback: (args) {
                      if (args.isEmpty) return null;
                      final first = args.first;
                      if (first is Map) {
                        _handlePageSnapshot(Map<String, dynamic>.from(first));
                      } else {
                        paymobLog('js bridge', first);
                      }
                      return null;
                    },
                  );
                  _probe?.cancel();
                  _probe = Timer.periodic(const Duration(seconds: 6), (_) {
                    unawaited(_probePage(controller));
                  });
                },
                onProgressChanged: (controller, progress) {
                  if (!mounted) return;
                  setState(() => _progress = progress / 100);
                },
                shouldOverrideUrlLoading: (controller, action) async {
                  return _navPolicy(action.request.url);
                },
                onLoadStart: (controller, url) {
                  _handleUri(url, source: 'start');
                },
                onLoadStop: (controller, url) {
                  _handleUri(url, source: 'stop');
                  unawaited(_probePage(controller));
                },
                onUpdateVisitedHistory: (controller, url, isReload) {
                  _handleUri(url, source: 'history');
                },
                onLoadResource: (controller, resource) {
                  final url = resource.url;
                  if (url != null && _isPaymentActivity(url)) {
                    _handleUri(url, source: 'resource');
                  }
                },
                onTitleChanged: (controller, title) {
                  if (title != null && title.startsWith('PAYMOB:')) {
                    paymobLog('title $title');
                    _sawReturn = true;
                    if (title.contains('success')) {
                      _paidHint = true;
                      _finish(paid: true, reason: title);
                    } else if (title.contains('failure')) {
                      _finish(paid: false, reason: title);
                    }
                  }
                },
                onConsoleMessage: (controller, message) {
                  final level = message.messageLevel;
                  if (level == ConsoleMessageLevel.ERROR ||
                      level == ConsoleMessageLevel.WARNING) {
                    paymobLog(
                      'js console $level: ${message.message}',
                    );
                  }
                },
                onReceivedError: (controller, request, error) {
                  paymobLog(
                    'webview error ${error.type} ${error.description} url=${request.url}',
                  );
                  _reason = error.description;
                },
                onReceivedHttpError: (controller, request, response) {
                  paymobLog(
                    'webview http ${response.statusCode} url=${request.url}',
                  );
                },
                onCreateWindow: (controller, action) async {
                  _openBankWindow(action);
                  return true;
                },
                onCloseWindow: (controller) {
                  paymobLog('checkout window closed');
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
