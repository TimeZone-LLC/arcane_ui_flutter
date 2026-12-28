import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:arcane_ui_flutter/src/styled_blend.dart';
import 'package:arcane_ui_flutter/src/styled_layout.dart';
import 'package:arcane_ui_flutter/src/styled_look.dart';
import 'package:arcane_ui_flutter/src/styled_node.dart';
import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

double _eased(a.BoxCurve curve, double at) => curve == a.BoxCurve.linear
    ? at
    : Cubic(
        curve.x1,
        curve.y1,
        curve.x2,
        curve.y2,
      ).transform(at.clamp(0, 1).toDouble());

double _seconds(Duration duration) =>
    duration.inMicroseconds / Duration.microsecondsPerSecond;

/// One value on its way to another.
class _Change {
  _Change({
    required this.from,
    required this.to,
    required this.start,
    required this.delay,
    required this.duration,
    required this.curve,
    this.back,
    this.share = 1,
  });
  final Object from, to;
  final double start, delay, duration;
  final a.BoxCurve curve;

  /// Where a reversed change came from, and how much of the way it has left.
  final Object? back;
  final double share;

  double progress(double now) {
    final double at = now - start - delay;
    if (at < 0) return 0;
    if (duration <= 0 || at >= duration) return 1;
    return _eased(curve, at / duration);
  }

  bool isDone(double now) => now - start >= delay + duration;
}

/// Runs the transitions and the animation of one box.
class Motion {
  Motion(this.box);
  final RenderStyledBox box;

  Ticker? _ticker;
  double _base = 0, _now = 0;

  final Map<Blend, _Change> _changes = <Blend, _Change>{};
  Map<Blend, Object> _targets = const <Blend, Object>{};

  a.BoxAnimation? _animation;
  double _started = 0;

  /// How far a box has come into view, for an animation that follows it.
  double? _entered;
  RenderStyledBox? _scroller;

  /// The style that shows now, on the way to [style].
  a.BoxStyle show(a.BoxStyle style, TextLook text, {required bool isNew}) {
    a.BoxStyle shown = _follow(style, text, isNew: isNew);
    shown = _animate(shown, text, isNew: isNew);
    _run(style);
    return shown;
  }

  // Transitions

  a.BoxStyle _follow(a.BoxStyle style, TextLook text, {required bool isNew}) {
    final List<a.BoxTransition> transitions =
        box.surroundings.changesAtOnce || style.transitions == null
        ? const <a.BoxTransition>[]
        : style.transitions!;
    final Map<Blend, Object> before = _targets;
    final Map<Blend, Object> targets = <Blend, Object>{};
    a.BoxStyle shown = style;
    for (final Blend blend in Blend.all) {
      final Object target = targets[blend] = blend.read(style, text);
      final a.BoxTransition? transition = _transitionFor(blend, transitions);
      if (isNew || transition == null || !before.containsKey(blend)) {
        _changes.remove(blend);
        continue;
      }
      _start(blend, before[blend]!, target, transition);
      final _Change? change = _changes[blend];
      if (change == null) continue;
      if (change.isDone(_now)) {
        _changes.remove(blend);
        continue;
      }
      shown = blend.write(shown, _valueOf(blend, change));
    }
    _targets = targets;
    return shown;
  }

  Object _valueOf(Blend blend, _Change change) =>
      blend.mix(change.from, change.to, change.progress(_now)) ?? change.to;

  void _start(
    Blend blend,
    Object before,
    Object target,
    a.BoxTransition transition,
  ) {
    final _Change? running = _changes[blend];
    if (running == null ? before == target : running.to == target) return;
    final double delay = _seconds(transition.delay);
    final double duration = _seconds(transition.duration);
    final Object from = running == null ? before : _valueOf(blend, running);
    if (from == target ||
        delay + duration <= 0 ||
        blend.mix(from, target, .5) == null) {
      _changes.remove(blend);
      return;
    }
    if (running != null && (running.back ?? running.from) == target) {
      // A change that turns around takes only as long as it has run.
      final double share =
          (running.progress(_now) * running.share + 1 - running.share)
              .abs()
              .clamp(0, 1)
              .toDouble();
      _changes[blend] = _Change(
        from: from,
        to: target,
        start: _now,
        delay: delay < 0 ? delay * share : delay,
        duration: duration * share,
        curve: transition.curve,
        back: running.to,
        share: share,
      );
      return;
    }
    _changes[blend] = _Change(
      from: from,
      to: target,
      start: _now,
      delay: delay,
      duration: duration,
      curve: transition.curve,
    );
  }

  static a.BoxTransition? _transitionFor(
    Blend blend,
    List<a.BoxTransition> transitions,
  ) {
    a.BoxTransition? found;
    for (final a.BoxTransition transition in transitions) {
      if (transition.of.contains(a.BoxChange.all) ||
          transition.of.contains(blend.change)) {
        found = transition;
      }
    }
    return found;
  }

  // Animation

  a.BoxStyle _animate(a.BoxStyle style, TextLook text, {required bool isNew}) {
    final a.BoxAnimation? animation =
        style.scrollFade != null || (style.animation?.frames.isEmpty ?? true)
        ? null
        : style.animation;
    if (animation == null) {
      _animation = null;
      _follows(null);
      return style;
    }
    if (_animation == null ||
        isNew ||
        !listEquals(_animation!.frames, animation.frames)) {
      _started = _now;
    }
    _animation = animation;
    double? at;
    if (animation.entry == null) {
      _follows(null);
      at = _timed(animation);
    } else {
      _followScroll();
      at = _entered == null ? null : _placed(animation);
    }
    return at == null ? style : _frameAt(animation, at, style, text);
  }

  /// How far the current round has come, or null where the animation shows
  /// nothing.
  double? _timed(a.BoxAnimation animation) {
    final double at = _now - _started - _seconds(animation.delay);
    if (at < 0) return animation.holdsStart ? _turned(animation, 0, 0) : null;
    final double length = _seconds(animation.duration);
    final int? count = animation.count;
    if (count != null && at >= length * count) {
      if (!animation.holdsEnd) return null;
      return count == 0
          ? _turned(animation, 0, 0)
          : _turned(animation, count - 1, 1);
    }
    if (length <= 0) return null;
    final int round = (at / length).floor();
    return _turned(animation, round, at / length - round);
  }

  double? _placed(a.BoxAnimation animation) {
    final a.EntryRange range = animation.entry!;
    final double length = range.end - range.start;
    final double at = length <= 0
        ? (_entered! < range.start ? -1 : 2)
        : (_entered! - range.start) / length;
    if (at < 0) return animation.holdsStart ? _turned(animation, 0, 0) : null;
    final int count = math.max(1, animation.count ?? 1);
    if (at >= 1) {
      return animation.holdsEnd ? _turned(animation, count - 1, 1) : null;
    }
    final int round = (at * count).floor();
    return _turned(animation, round, at * count - round);
  }

  static double _turned(a.BoxAnimation animation, int round, double at) =>
      animation.alternates && round.isOdd ? 1 - at : at;

  a.BoxStyle _frameAt(
    a.BoxAnimation animation,
    double at,
    a.BoxStyle style,
    TextLook text,
  ) {
    final Surroundings around = box.surroundings;
    a.BoxStyle shown = style;
    for (final Blend blend in Blend.all) {
      double before = 0, after = 1;
      Object? from, to;
      for (final a.BoxFrame frame in animation.frames) {
        if (!blend.isIn(frame.style)) continue;
        final Object value = blend.read(
          frame.style,
          text.under(frame.style, around, sizes: box),
        );
        if (frame.at <= at || frame.at <= 0) {
          before = frame.at;
          from = value;
        }
        if (frame.at >= at && to == null && frame.at > before ||
            frame.at >= 1 && to == null) {
          after = frame.at;
          to = value;
        }
      }
      if (from == null && to == null) continue;
      final Object plain = blend.read(style, text);
      from ??= plain;
      to ??= plain;
      final double share = after <= before
          ? 1
          : ((at - before) / (after - before)).clamp(0, 1).toDouble();
      final double eased = _eased(animation.curve, share);
      shown = blend.write(
        shown,
        blend.mix(from, to, eased) ?? (eased < .5 ? from : to),
      );
    }
    return shown;
  }

  // Entry

  void _followScroll() {
    RenderStyledBox? scroller = box.enclosing;
    while (scroller != null && !scroller.isPage && !scroller.look.scrolls) {
      scroller = scroller.enclosing;
    }
    _follows(scroller);
  }

  void _follows(RenderStyledBox? scroller) {
    if (_scroller == scroller) return;
    _scroller?.entries.remove(this);
    _scroller = scroller?..entries.add(this);
    _entered = null;
  }

  /// Works out again how far the box has come into view.
  void enter() {
    final RenderStyledBox? scroller = _scroller;
    final Place? place = box.place;
    if (scroller == null || place == null || scroller.fragment == null) return;
    final Fragment seen = scroller.fragment!;
    final double top = scroller.offsetTo(box).dy - seen.border.top;
    final double room = seen.height - seen.border.along;
    final double height = math.max(1, math.min(place.size.height, room));
    final double entered = (room - top) / height;
    final double limited = entered.clamp(-1, 2).toDouble();
    if (limited == _entered) return;
    _entered = limited;
    box.restyleMoving();
  }

  // Time

  void _run(a.BoxStyle style) {
    final a.BoxAnimation? animation = _animation;
    bool runs = _changes.isNotEmpty;
    bool isPaint = _changes.keys.every((Blend blend) => blend.isPaint);
    if (animation != null && animation.entry == null) {
      final int? count = animation.count;
      final double end = count == null
          ? double.infinity
          : _seconds(animation.delay) + _seconds(animation.duration) * count;
      if (_now - _started < end) {
        runs = true;
        isPaint =
            isPaint &&
            !Blend.all.any(
              (Blend blend) =>
                  !blend.isPaint &&
                  animation.frames.any(
                    (a.BoxFrame frame) => blend.isIn(frame.style),
                  ),
            );
      }
    }
    if (!runs) {
      _pause();
      return;
    }
    if (_ticker?.isActive ?? false) return;
    _ticker ??= box.vsync.createTicker(_tick);
    _base = _now;
    _ticker!.start();
    _movesAlone(isPaint);
  }

  void _movesAlone(bool value) {
    // The look that this belongs to is not in place before the frame is done.
    SchedulerBinding.instance.addPostFrameCallback((Duration _) {
      if (box.attached) {
        box.movesAlone = value && (_ticker?.isActive ?? false);
      }
    }, debugLabel: 'Motion.movesAlone');
  }

  void _tick(Duration elapsed) {
    _now = _base + _seconds(elapsed);
    box.restyleMoving();
  }

  void _pause() {
    if (!(_ticker?.isActive ?? false)) return;
    _ticker!.stop();
    _movesAlone(false);
  }

  /// Holds everything while the box is off the page.
  void stop() {
    _pause();
    _changes.clear();
    _targets = const <Blend, Object>{};
    _follows(null);
  }

  void dispose() {
    _follows(null);
    _ticker?.dispose();
    _ticker = null;
  }
}
