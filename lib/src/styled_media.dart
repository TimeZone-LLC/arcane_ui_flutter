import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/styled_box.dart';
import 'package:arcane_ui_flutter/src/styled_layout.dart';
import 'package:arcane_ui_flutter/src/styled_look.dart';
import 'package:arcane_ui_flutter/src/styled_node.dart';
import 'package:arcane_ui_flutter/src/styled_page.dart';
import 'package:arcane_ui_flutter/src/styled_path.dart';
import 'package:arcane_ui_flutter/src/styled_pictures.dart';
import 'package:arcane_ui_flutter/src/styled_shape.dart';
import 'package:arcane_ui_flutter/src/styled_speech.dart';
import 'package:arcane_ui_flutter/src/styled_window.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// The frame that a picture or drawing shows through.
RRect _insideFrame(RenderStyledBox box, Rect rect) {
  final Fragment fragment = box.fragment!;
  final Offset corner =
      rect.topLeft - Offset(fragment.contentLeft, fragment.contentTop);
  return insideOf(
    cornersOf(box.look, corner & Size(fragment.width, fragment.height)),
    fragment.frame,
  );
}

class _Picture implements Replaced {
  _Picture(
    this.givenWidth,
    this.givenHeight,
    this.image,
    this.density,
    this.onNeeded,
  );

  /// The size that keeps the place free until the file is here.
  final double? givenWidth, givenHeight;
  final ui.Image? image;

  /// The pixels of the file for each pixel of the page.
  final double density;

  /// Runs once the picture is about to be seen.
  final VoidCallback onNeeded;

  late final Size _file = switch (image) {
    null => Size(givenWidth ?? 0, givenHeight ?? 0),
    final ui.Image image =>
      Size(image.width.toDouble(), image.height.toDouble()) / density,
  };

  @override
  double get width => _file.width;
  @override
  double get height => _file.height;
  @override
  double? get ratio => _file.isEmpty ? null : _file.width / _file.height;
  @override
  bool get keepsSize => true;

  @override
  void paint(PaintingContext context, Rect rect, RenderStyledBox box) {
    final ui.Image? image = this.image;
    if (image == null) {
      onNeeded();
      return;
    }
    if (rect.isEmpty) return;
    final a.BoxStyle style = box.look.style;
    final double wide = _file.width, tall = _file.height;
    final a.BoxFit fit = style.fit ?? a.BoxFit.fill;
    final double across = rect.width / wide, along = rect.height / tall;
    final double least = math.min(across, along);
    final (double scaleX, double scaleY) = switch (fit) {
      a.BoxFit.fill => (across, along),
      a.BoxFit.contain => (least, least),
      a.BoxFit.cover => (math.max(across, along), math.max(across, along)),
      a.BoxFit.fitWidth => (across, across),
      a.BoxFit.fitHeight => (along, along),
      a.BoxFit.none => (1, 1),
      a.BoxFit.scaleDown => (math.min(1, least), math.min(1, least)),
    };
    final Size size = Size(wide * scaleX, tall * scaleY);
    const a.Length middle = a.Length.percent(50);
    final a.Shift point = style.fitPoint ?? const a.Shift(x: middle, y: middle);
    final Rect shown =
        rect.topLeft +
            Offset(
              box.look.lengthOr(point.x, rect.width - size.width),
              box.look.lengthOr(point.y, rect.height - size.height),
            ) &
        size;
    final RRect frame = _insideFrame(box, rect);
    final bool cuts =
        !frame.isRect ||
        shown.left < rect.left ||
        shown.top < rect.top ||
        shown.right > rect.right ||
        shown.bottom > rect.bottom;
    final Canvas canvas = context.canvas;
    if (cuts) {
      canvas
        ..save()
        ..clipRRect(frame);
    }
    canvas.drawImageRect(
      image,
      Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
      shown,
      Paint()..filterQuality = FilterQuality.medium,
    );
    if (cuts) canvas.restore();
  }
}

class ImageHost extends StatefulWidget {
  const ImageHost(this.image, {super.key});
  final a.StyledImage image;

  @override
  State<ImageHost> createState() => _ImageHostState();
}

class _ImageHostState extends State<ImageHost> with TickerProviderStateMixin {
  ImageStream? _stream;
  ImageInfo? _info;
  String? _source;
  double _density = 1, _nextDensity = 1;
  bool _isNeeded = false;
  late final ImageStreamListener _listener = ImageStreamListener(
    _arrive,
    onError: (Object error, StackTrace? stack) {},
  );

  void _arrive(ImageInfo info, bool synchronous) {
    if (!mounted) {
      info.dispose();
      return;
    }
    setState(() {
      _info?.dispose();
      _info = info;
      _density = _nextDensity;
    });
    widget.image.onLoaded?.call();
  }

  /// The file for the least density that is no coarser than the screen, or the
  /// sharpest one.
  (String, double) _choose(double ratio) {
    String best = widget.image.source;
    double found = 1;
    for (final a.ImageDensity file in widget.image.densities) {
      final bool better = found < ratio
          ? file.density > found
          : file.density >= ratio && file.density < found;
      if (!better) continue;
      found = file.density;
      best = file.source;
    }
    return (best, found);
  }

  void _load() {
    if (widget.image.lazy && !_isNeeded) {
      _wait();
      return;
    }
    final (String source, double density) = _choose(
      MediaQuery.devicePixelRatioOf(context),
    );
    if (source == _source) return;
    _source = source;
    _nextDensity = density;
    _stream?.removeListener(_listener);
    _stream = pictureAt(source)?.resolve(createLocalImageConfiguration(context))
      ?..addListener(_listener);
  }

  RenderStyledPage? _page;
  RenderStyledBox? _place;

  /// Without a page around, the picture loads once it is painted.
  void _wait() {
    if (_place != null) return;
    SchedulerBinding.instance.addPostFrameCallback((Duration _) {
      if (!mounted || _isNeeded || _place != null) return;
      final RenderStyledBox box =
          context.findRenderObject()! as RenderStyledBox;
      _place = box;
      if (box.page case final RenderStyledPage page) {
        _page = page
          ..awaited[box] = _onNeeded
          ..tellNear();
      }
    }, debugLabel: 'StyledImage.wait');
  }

  void _onNeeded() {
    if (_isNeeded) return;
    _isNeeded = true;
    if (!widget.image.lazy) return;
    whenFree(() {
      if (mounted) _load();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _load();
  }

  late List<a.BoxStyle> _styles = _sized(widget.image);

  static List<a.BoxStyle> _sized(a.StyledImage image) => <a.BoxStyle>[
    if (image.width case final double width)
      a.BoxStyle(width: a.Length.px(width)),
    ...image.styles,
    ?movingStyle(image.moving),
  ];

  @override
  void didUpdateWidget(ImageHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.image != widget.image) _styles = _sized(widget.image);
    _load();
  }

  @override
  void dispose() {
    _page?.awaited.remove(_place);
    _stream?.removeListener(_listener);
    _info?.dispose();
    super.dispose();
  }

  _Picture? _content;

  @override
  Widget build(BuildContext context) {
    final a.StyledImage image = widget.image;
    final _Picture? before = _content;
    if (before == null ||
        before.givenWidth != image.width ||
        before.givenHeight != image.height ||
        before.image != _info?.image) {
      _content = _Picture(
        image.width,
        image.height,
        _info?.image,
        _density,
        _onNeeded,
      );
    }
    return BoxRender(
      vsync: this,
      setup: BoxSetup(
        tag: a.BoxTag.span,
        name: 'img',
        styles: _styles,
        groups: image.groups,
        id: image.id,
        content: _content,
        speech: BoxSpeech(alt: image.alt),
        surroundings: InsideStyled.of(context) ? null : surroundingsOf(context),
      ),
    );
  }
}

class _Drawing implements Replaced {
  const _Drawing(this.drawing);
  final a.StyledDrawing drawing;

  @override
  double get width => drawing.width ?? drawing.size;
  @override
  double get height => drawing.height ?? drawing.size;
  @override
  double? get ratio => width > 0 && height > 0 ? width / height : null;
  @override
  bool get keepsSize => false;

  @override
  void paint(PaintingContext context, Rect rect, RenderStyledBox box) {
    context.canvas
      ..save()
      ..clipRRect(_insideFrame(box, rect));
    paintDrawing(
      context.canvas,
      rect,
      drawing.paths,
      Size(drawing.grid, drawing.gridHeight ?? drawing.grid),
      circles: drawing.circles,
      stroke: drawing.stroke,
      color: box.look.text.color,
      ends: drawing.ends,
      corners: drawing.corners,
      fill: switch (drawing.fill) {
        null => null,
        final a.Color fill => inkOf(
          fill.lit(dark: box.look.around.night),
          box.look.text.color,
        ),
      },
    );
    context.canvas.restore();
  }
}

class DrawingHost extends StatefulWidget {
  const DrawingHost(this.drawing, {super.key});
  final a.StyledDrawing drawing;

  @override
  State<DrawingHost> createState() => _DrawingHostState();
}

class _DrawingHostState extends State<DrawingHost>
    with TickerProviderStateMixin {
  late _Drawing _content = _Drawing(widget.drawing);
  late List<a.BoxStyle> _styles = _sized(widget.drawing);

  static List<a.BoxStyle> _sized(a.StyledDrawing drawing) => <a.BoxStyle>[
    a.BoxStyle(
      width: a.Length.px(drawing.width ?? drawing.size),
      height: a.Length.px(drawing.height ?? drawing.size),
    ),
    ...drawing.styles,
  ];

  @override
  void didUpdateWidget(DrawingHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.drawing != widget.drawing) {
      _content = _Drawing(widget.drawing);
      _styles = _sized(widget.drawing);
    }
  }

  @override
  Widget build(BuildContext context) => BoxRender(
    vsync: this,
    setup: BoxSetup(
      tag: a.BoxTag.span,
      name: 'svg',
      styles: _styles,
      groups: widget.drawing.groups,
      content: _content,
      speech: const BoxSpeech(alt: ''),
      surroundings: InsideStyled.of(context) ? null : surroundingsOf(context),
    ),
  );
}
