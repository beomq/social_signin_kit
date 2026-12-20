import 'dart:convert';
import 'dart:js_interop';

import 'package:material_ui/material_ui.dart';

import 'preview.dart';

@JS()
external void connectPreview(JSFunction render);

@JS()
external void reportPreview(JSString message);

void main() => runApp(
  MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(fontFamily: 'PreviewLabels'),
    home: const Material(color: Color(0xfffffdf7), child: _Host()),
  ),
);

class _Host extends StatefulWidget {
  const _Host();

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  Preview? current;
  int latest = 0;

  @override
  void initState() {
    super.initState();
    connectPreview(
      ((JSString json) {
        _render(json.toDart);
      }).toJS,
    );
  }

  Future<void> _render(String json) async {
    final next = Preview.fromJson(jsonDecode(json));
    latest = next.revision;
    var failed = false;
    await Future.wait([
      for (final item in next.items)
        precacheImage(
          item.logo,
          context,
          onError: (error, stack) {
            failed = true;
          },
        ),
    ]);
    if (!mounted || latest != next.revision) return;
    if (failed) {
      reportPreview(
        jsonEncode({'type': 'preview:error', 'revision': next.revision}).toJS,
      );
      return;
    }
    setState(() => current = next);
  }

  @override
  Widget build(BuildContext context) {
    final preview = current;
    if (preview == null) return const SizedBox.shrink();
    return ButtonPreview(
      preview: preview,
      onLayout: (bounds) {
        if (preview.revision != latest) return;
        reportPreview(
          jsonEncode({
            'type': 'preview:layout',
            'revision': preview.revision,
            'bounds': [
              for (final rect in bounds)
                [rect.left, rect.top, rect.width, rect.height],
            ],
          }).toJS,
        );
      },
    );
  }
}
