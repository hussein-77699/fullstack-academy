import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'models.dart';

/// Pure grading helpers (unit-tested).
bool evalTextCheck(Check check, String code) {
  switch (check.type) {
    case 'contains':
      return code.contains(check.value);
    case 'notContains':
      return !code.contains(check.value);
    default:
      return false;
  }
}

bool allPassed(List<bool> results) =>
    results.isNotEmpty && results.every((r) => r);

String _escapeScript(String code) =>
    code.replaceAll('</script', r'<\/script');

/// Builds a fully offline HTML document that runs [code] in the WebView,
/// captures console output and errors, and (when [jsChecks] is non-empty)
/// evaluates each JS boolean expression and reports results back through
/// the AcademyBridge JavaScript channel as JSON:
/// {logs: [...], errors: [...], results: [bool, ...]}
String buildRunDocument(String code, List<Check> jsChecks) {
  final trimmed = code.trimLeft();
  final isHtml = trimmed.startsWith('<');
  final checksJson = jsonEncode(jsChecks.map((c) => c.value).toList());
  final harness = '''
<script>
(function(){
  var logs = window.__logs || [];
  var errors = window.__errors || [];
  var checks = $checksJson;
  var results = checks.map(function(expr){
    try { return !!eval(expr); }
    catch(e) { errors.push('اختبار: ' + e.message); return false; }
  });
  setTimeout(function(){
    try {
      AcademyBridge.postMessage(JSON.stringify({logs: logs, errors: errors, results: results}));
    } catch(e) {}
  }, 50);
})();
</script>''';
  const capture = '''
<script>
window.__logs = []; window.__errors = [];
(function(){
  var orig = console.log;
  console.log = function(){
    var parts = [];
    for (var i = 0; i < arguments.length; i++) {
      var a = arguments[i];
      parts.push(typeof a === 'object' ? JSON.stringify(a) : String(a));
    }
    window.__logs.push(parts.join(' '));
    orig.apply(console, arguments);
  };
  window.onerror = function(msg){ window.__errors.push(String(msg)); return true; };
})();
</script>''';
  final body = isHtml
      ? code
      : '<script>\n${_escapeScript(code)}\n</script>';
  return '''
<!DOCTYPE html>
<html dir="rtl" lang="ar">
<head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<style>body{font-family:sans-serif;padding:12px;background:#ffffff;color:#111827}</style>
$capture
</head>
<body>
$body
$harness
</body>
</html>''';
}

/// Builds a preview document from separate HTML/CSS/JS panes (playground).
String buildPlaygroundDocument(String html, String css, String js) {
  return buildRunDocument(
    '<style>\n$css\n</style>\n$html\n<script>\n${_escapeScript(js)}\n</script>',
    const [],
  );
}

class RunResult {
  final List<String> logs;
  final List<String> errors;
  final List<bool> jsResults;
  const RunResult(this.logs, this.errors, this.jsResults);
}

/// Embedded offline WebView that (re)runs [document] whenever [runToken]
/// changes, reporting console/errors/test results via [onResult].
class CodeRunner extends StatefulWidget {
  final String document;
  final int runToken;
  final void Function(RunResult) onResult;
  final double height;
  const CodeRunner({
    super.key,
    required this.document,
    required this.runToken,
    required this.onResult,
    this.height = 240,
  });

  @override
  State<CodeRunner> createState() => _CodeRunnerState();
}

class _CodeRunnerState extends State<CodeRunner> {
  late final WebViewController _controller;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..addJavaScriptChannel(
        'AcademyBridge',
        onMessageReceived: (message) {
          try {
            final j = jsonDecode(message.message) as Map<String, dynamic>;
            widget.onResult(RunResult(
              ((j['logs'] as List?) ?? []).map((e) => '$e').toList(),
              ((j['errors'] as List?) ?? []).map((e) => '$e').toList(),
              ((j['results'] as List?) ?? []).map((e) => e == true).toList(),
            ));
          } catch (_) {
            // Ignore malformed bridge messages.
          }
        },
      )
      ..loadHtmlString(widget.document);
  }

  @override
  void didUpdateWidget(CodeRunner old) {
    super.didUpdateWidget(old);
    if (old.runToken != widget.runToken) {
      _controller.loadHtmlString(widget.document);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: widget.height,
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).dividerColor),
        borderRadius: BorderRadius.circular(12),
      ),
      clipBehavior: Clip.antiAlias,
      child: WebViewWidget(controller: _controller),
    );
  }
}

/// LTR monospace code field with line numbers.
class CodeField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final int minLines;
  final void Function(String)? onChanged;
  const CodeField({
    super.key,
    required this.controller,
    required this.label,
    this.minLines = 8,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        minLines: minLines,
        maxLines: minLines + 10,
        keyboardType: TextInputType.multiline,
        autocorrect: false,
        enableSuggestions: false,
        style: const TextStyle(fontFamily: 'monospace', fontSize: 13.5, height: 1.45),
        decoration: InputDecoration(
          labelText: label,
          alignLabelWithHint: true,
          border: const OutlineInputBorder(),
          filled: true,
        ),
      ),
    );
  }
}
