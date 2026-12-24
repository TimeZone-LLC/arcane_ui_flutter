import 'dart:async';

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'styled_pump.dart';
import 'theme_fonts.dart';

a.StyledBox _tall(double height, {String? id}) => a.StyledBox(
  id: id,
  styles: <a.BoxStyle>[a.BoxStyle(height: a.Length.px(height))],
);

/// A small site with a page for every address.
class _Site extends a.StatefulWidget {
  const _Site(this.history, this.onWindow, {this.answer});
  final a.MemoryHistory history;
  final a.ValueChanged<a.PageWindow> onWindow;

  /// Holds the next page back until it comes.
  final Future<bool> Function(Uri address)? answer;

  @override
  a.State<_Site> createState() => _SiteState();
}

class _SiteState extends a.State<_Site> {
  late Uri _shown = widget.history.location;

  @override
  a.Widget build(a.BuildContext context) => a.Routes(
    history: widget.history,
    child: a.StyledPage(
      style: plainStyle,
      scrollInset: 20,
      routes: a.PageRoutes(
        focus: 'main',
        open: (Uri address) async {
          if (!(await widget.answer?.call(address) ?? true)) return false;
          setState(() => _shown = address);
          return true;
        },
      ),
      child: a.StyledBox(
        children: <a.Widget>[
          Peek(widget.onWindow),
          a.StyledBox.text(
            'Next',
            id: 'link',
            tag: a.BoxTag.a,
            href: '/next#low',
            styles: const <a.BoxStyle>[a.BoxStyle(display: a.BoxDisplay.block)],
          ),
          a.StyledBox(
            id: 'main',
            tabIndex: -1,
            children: <a.Widget>[a.TextRun('Page ${_shown.path}')],
          ),
          _tall(952),
          _tall(100, id: 'low'),
          _tall(2000),
        ],
      ),
    ),
  );
}

void main() {
  setUpAll(loadThemeFonts);

  testWidgets('a link leads to the next page and back to the same place', (
    WidgetTester tester,
  ) async {
    late a.PageWindow window;
    final a.MemoryHistory history = a.MemoryHistory();
    await pumpPage(
      tester,
      _Site(history, (a.PageWindow found) => window = found),
    );
    window.scroll.moveTo(y: 10);
    await tester.pump();
    await tester.tapAt(areaOf(tester, 'link').centerLeft + const Offset(5, 0));
    await tester.pumpAndSettle();
    expect(history.location.toString(), '/next#low');
    expect(window.address.toString(), '/next#low');
    // Two lines of 24 and 952 are above the place, and 20 stay free.
    expect(window.scroll.y, 980);
    expect(window.hasFocus, isTrue);

    window.scroll.moveTo(y: 1500);
    await tester.pump();
    window.open('#low');
    await tester.pumpAndSettle();
    expect(window.scroll.y, 980);
    expect(history.snapshot(), <String>['/', '/next#low']);

    history.back();
    await tester.pumpAndSettle();
    expect(window.address.toString(), '/');
    expect(window.scroll.y, 10);
  });

  testWidgets('only the last of two answers changes the page', (
    WidgetTester tester,
  ) async {
    late a.PageWindow window;
    final a.MemoryHistory history = a.MemoryHistory();
    final Map<String, Completer<bool>> answers = <String, Completer<bool>>{
      '/slow': Completer<bool>(),
      '/fast': Completer<bool>(),
    };
    await pumpPage(
      tester,
      _Site(
        history,
        (a.PageWindow found) => window = found,
        answer: (Uri address) => answers[address.path]!.future,
      ),
    );
    window
      ..open('/slow')
      ..open('/fast');
    expect(window.address.path, '/');
    answers['/fast']!.complete(true);
    await tester.pumpAndSettle();
    expect(window.address.path, '/fast');
    answers['/slow']!.complete(true);
    await tester.pumpAndSettle();
    expect(window.address.path, '/fast');
    expect(history.snapshot(), <String>['/', '/fast']);
  });

  testWidgets('rename gives the page another address without a step', (
    WidgetTester tester,
  ) async {
    late a.PageWindow window;
    final a.MemoryHistory history = a.MemoryHistory(Uri.parse('/docs?q=a'));
    await pumpPage(
      tester,
      _Site(history, (a.PageWindow found) => window = found),
    );
    window.rename('?q=b');
    expect(window.address.toString(), '/docs?q=b');
    expect(history.snapshot(), <String>['/docs?q=b']);
  });

  testWidgets('a link to another site goes to the platform', (
    WidgetTester tester,
  ) async {
    late a.PageWindow window;
    final List<Uri> opened = <Uri>[];
    final a.PlatformServices services = a.PlatformServices()
      ..register(a.Operation.open, (Uri target) async {
        opened.add(target);
        return const a.Result<void>.success(null);
      });
    await pumpPage(
      tester,
      a.StyledPage(
        style: plainStyle,
        child: a.StyledBox(
          children: <a.Widget>[
            Peek((a.PageWindow found) => window = found),
            a.StyledBox.text(
              'Out',
              id: 'out',
              tag: a.BoxTag.a,
              href: 'https://example.com/a',
            ),
          ],
        ),
      ),
      services: services,
    );
    await tester.tapAt(areaOf(tester, 'out').center);
    await tester.pump(const Duration(milliseconds: 400));
    window.open('mailto:me@example.com');
    await tester.pump();
    expect(opened.map((Uri target) => '$target'), <String>[
      'https://example.com/a',
      'mailto:me@example.com',
    ]);
  });

  testWidgets('watch tells when a box comes into sight and leaves it', (
    WidgetTester tester,
  ) async {
    late a.PageWindow window;
    await pumpBoxes(tester, <a.Widget>[
      Peek((a.PageWindow found) => window = found),
      _tall(500),
      _tall(100, id: 'seen'),
      _tall(1000),
    ]);
    final List<bool> told = <bool>[];
    final a.VoidCallback end = window.watch('seen', told.add);
    Future<List<bool>> at(double y) async {
      window.scroll.moveTo(y: y);
      await tester.pump();
      await tester.pump();
      return told;
    }

    expect(await at(0), <bool>[false]);
    expect(await at(250), <bool>[false, true]);
    expect(await at(300), <bool>[false, true]);
    expect(await at(700), <bool>[false, true, false]);
    end();
    expect(await at(300), <bool>[false, true, false]);
  });

  testWidgets('reveal moves boxes that scroll as well', (
    WidgetTester tester,
  ) async {
    late a.PageWindow window;
    await pumpBoxes(tester, <a.Widget>[
      Peek((a.PageWindow found) => window = found),
      _tall(500),
      a.StyledBox(
        id: 'list',
        styles: const <a.BoxStyle>[
          a.BoxStyle(height: a.Length.px(100), overflowY: a.BoxOverflow.auto),
        ],
        children: <a.Widget>[
          _tall(300),
          _tall(20, id: 'item'),
          _tall(300),
        ],
      ),
      _tall(1000),
    ]);
    window.reveal('item', nearest: true);
    await tester.pump();
    expect(window.scrollOf('list')!.y, 220);
    expect(window.scroll.y, 300);
    window.reveal('item', nearest: true);
    await tester.pump();
    expect(window.scroll.y, 300);
    window.reveal('item');
    await tester.pump();
    expect(window.areaOf('item')!.top, 0);
    expect(window.scrollOf('nothing'), isNull);
    expect(window.areaOf('nothing'), isNull);
  });

  testWidgets('copy, frames, sizes and notes work as in a browser', (
    WidgetTester tester,
  ) async {
    late a.PageWindow window;
    await pumpBoxes(tester, <a.Widget>[
      Peek((a.PageWindow found) => window = found),
    ]);
    final List<Object?> sent = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (MethodCall call) async {
        if (call.method == 'Clipboard.setData') sent.add(call.arguments);
        return null;
      },
    );
    expect(await window.copy('a word'), isTrue);
    expect(sent, <Object?>[
      <String, Object?>{'text': 'a word'},
    ]);

    final List<Duration> frames = <Duration>[];
    final a.VoidCallback stop = window.everyFrame(frames.add);
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 16));
    stop();
    await tester.pump(const Duration(milliseconds: 16));
    expect(frames, hasLength(2));
    expect(frames[1] - frames[0], const Duration(milliseconds: 16));

    int sizes = 0;
    final a.VoidCallback end = window.onResize(() => sizes++);
    tester.view.physicalSize = const Size(500, 300);
    await tester.pump();
    await tester.pump();
    expect((sizes, window.width, window.height), (1, 500, 300));
    end();

    window.remember('look', 'dark');
    expect(window.recall('look'), 'dark');
    window.remember('look', null);
    expect(window.recall('look'), isNull);
  });
}
