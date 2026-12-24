import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/arcane_ui_flutter.dart';
import 'package:arcane_ui_flutter/testing.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// Shows [page] in a window of [size] at one pixel per pixel.
Future<void> pumpPage(
  WidgetTester tester,
  a.Widget page, {
  Size size = const Size(400, 300),
  a.PlatformServices? services,
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ArcaneApp(services: services ?? a.PlatformServices(), child: page),
  );
  await tester.pump();
}

/// Shows [children] on a plain white page.
Future<void> pumpBoxes(
  WidgetTester tester,
  List<a.Widget> children, {
  Size size = const Size(400, 300),
}) => pumpPage(
  tester,
  a.StyledPage(
    style: plainStyle,
    child: a.StyledBox(children: children),
  ),
  size: size,
);

const a.BoxStyle plainStyle = a.BoxStyle(
  background: a.Color(0xffffffff),
  color: a.Color(0xff000000),
  fonts: <String>['Inter'],
  fontSize: a.Length.px(16),
  leading: 1.5,
);

/// Where the box called [id] is on the page.
Rect areaOf(WidgetTester tester, String id) =>
    styledBoxesIn(tester.binding.rootElement!)
        .firstWhere((PlacedBox box) => box.id == id)
        .rect!;

/// The colors on the screen.
class Pixels {
  Pixels(this.width, this.height, this._bytes);
  final int width, height;
  final ByteData _bytes;

  static Future<Pixels> of(ui.Image image) async => Pixels(
    image.width,
    image.height,
    (await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba))!,
  );

  /// The value of [channel] at a point, from red to alpha.
  int channel(int x, int y, int channel) =>
      _bytes.getUint8((y * width + x) * 4 + channel);

  Color at(num x, num y) {
    final int left = x.floor(), top = y.floor();
    return Color.fromARGB(
      channel(left, top, 3),
      channel(left, top, 0),
      channel(left, top, 1),
      channel(left, top, 2),
    );
  }
}

Future<Pixels> pixelsOf(WidgetTester tester) async {
  final RenderView view = tester.binding.renderViews.first;
  final OffsetLayer layer = view.debugLayer! as OffsetLayer;
  return (await tester.runAsync(() async {
    final ui.Image image = await layer.toImage(view.paintBounds);
    final Pixels pixels = await Pixels.of(image);
    image.dispose();
    return pixels;
  }))!;
}

/// Matches a color whose channels are all within [slack] of [wanted].
Matcher closeTo8(Color wanted, {int slack = 6}) =>
    predicate<Color>((Color got) {
      int far(double a, double b) => ((a - b) * 255).round().abs();
      return far(got.r, wanted.r) <= slack &&
          far(got.g, wanted.g) <= slack &&
          far(got.b, wanted.b) <= slack &&
          far(got.a, wanted.a) <= slack;
    }, 'close to $wanted');

/// Hands the window of the page to a test.
class Peek extends a.StatelessWidget {
  const Peek(this.onWindow, {super.key});
  final a.ValueChanged<a.PageWindow> onWindow;

  @override
  a.Widget build(a.BuildContext context) {
    onWindow(a.PageWindow.of(context));
    return const a.StyledBox();
  }
}
