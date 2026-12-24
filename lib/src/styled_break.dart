/// How a character behaves next to a possible line break, after UAX 14.
enum _Kind {
  letter,
  ideograph,
  opening,
  closing,
  quote,
  glue,
  after,
  hyphen,
  dash,
  leader,
  prefix,
  postfix,
  object,
  mark,
}

const String _closers =
    '!),.:;?]}\u3001\u3002\uff0c\uff0e\uff01\uff1f\uff09'
    '\u300d\u300f\u3011\u3015\u3017\u3009\u300b';
const String _openers = '([{<\u300c\u300e\u3010\u3014\u3016\u3008\u300a\uff08';
const String _quotes = '"\'\u201c\u201d\u2018\u2019\u00ab\u00bb';

_Kind _kindOf(int c) {
  switch (c) {
    case 0xfffc:
      return _Kind.object;
    case 0xa0 || 0x202f || 0x2011 || 0x2007 || 0x2060 || 0xfeff:
      return _Kind.glue;
    case 0x2d:
      return _Kind.hyphen;
    case 0x2010 || 0x2012 || 0x2013 || 0xad || 0x9 || 0x2f:
      return _Kind.after;
    case 0x2014:
      return _Kind.dash;
    case 0x2026 || 0x2025 || 0x2024:
      return _Kind.leader;
    case 0x24 || 0xa3 || 0xa5 || 0x20ac || 0x2116:
      return _Kind.prefix;
    case 0x25 || 0xb0 || 0x2030 || 0x2032 || 0x2033:
      return _Kind.postfix;
    case 0x200d || >= 0x300 && <= 0x36f || >= 0xfe00 && <= 0xfe0f || 0x20e3:
      return _Kind.mark;
  }
  if (c < 0x80 || c >= 0x2010 && c < 0x2030 || c >= 0x3000 && c < 0x3020) {
    final String letter = String.fromCharCode(c);
    if (_closers.contains(letter)) return _Kind.closing;
    if (_openers.contains(letter)) return _Kind.opening;
  }
  if (c < 0x2030 && _quotes.contains(String.fromCharCode(c))) {
    return _Kind.quote;
  }
  if (c >= 0xff01 && c <= 0xff1f) {
    return _closers.contains(String.fromCharCode(c))
        ? _Kind.closing
        : _openers.contains(String.fromCharCode(c))
        ? _Kind.opening
        : _Kind.ideograph;
  }
  if (c >= 0x1f3fb && c <= 0x1f3ff) return _Kind.mark;
  final bool broad =
      c >= 0x2e80 && c <= 0x9fff ||
      c >= 0xac00 && c <= 0xd7a3 ||
      c >= 0xf900 && c <= 0xfaff ||
      c >= 0xff20 && c <= 0xffef ||
      c >= 0x1f000 && c <= 0x1faff ||
      c >= 0x20000 && c <= 0x3ffff;
  return broad ? _Kind.ideograph : _Kind.letter;
}

bool _isDigit(int c) => c >= 0x30 && c <= 0x39;
bool _isLetterOrDigit(int c) =>
    _isDigit(c) || c >= 0x41 && c <= 0x5a || c >= 0x61 && c <= 0x7a;

/// Between two ASCII characters browsers use a table that is stricter than
/// Unicode: a slash never ends a line, and a question mark can.
bool _breaksPlain(int earlier, int before, int after) {
  if (before == 0x2d) {
    if (_isDigit(after)) return _isLetterOrDigit(earlier);
    return !r'!$),./:;?]}'.contains(String.fromCharCode(after));
  }
  if (before == 0x3f) {
    return !'!"\'),./:;?]}'.contains(String.fromCharCode(after));
  }
  return '(<[{'.contains(String.fromCharCode(after)) &&
      r'!"#%&)*+,.:;=>\]|}~'.contains(String.fromCharCode(before));
}

/// Whether a line can end between [before] and [after]. Spaces are not asked
/// about here: a line can always end after them.
bool canBreak(int earlier, int before, int after) {
  if (before < 0) return false;
  if (before == 0x200b) return after != 0x200b;
  if (before < 0x7f && after < 0x7f) {
    return _breaksPlain(earlier, before, after);
  }
  final _Kind left = _kindOf(before), right = _kindOf(after);
  if (before == 0x200d || right == _Kind.mark) return false;
  switch (right) {
    case _Kind.closing || _Kind.quote || _Kind.leader || _Kind.after:
      return false;
    case _Kind.hyphen:
      return false;
    case _Kind.glue:
      return left == _Kind.after || left == _Kind.hyphen;
    case _:
  }
  switch (left) {
    case _Kind.opening || _Kind.glue || _Kind.quote:
      return false;
    case _Kind.object ||
        _Kind.after ||
        _Kind.hyphen ||
        _Kind.dash ||
        _Kind.leader:
      return !(left == _Kind.dash && right == _Kind.dash);
    case _Kind.ideograph || _Kind.mark:
      return right != _Kind.postfix;
    case _Kind.closing:
      return right == _Kind.dash ||
          right == _Kind.object ||
          right == _Kind.ideograph ||
          right == _Kind.opening ||
          right == _Kind.prefix ||
          right == _Kind.postfix ||
          (before >= 0x80 && right == _Kind.letter);
    case _:
      return right == _Kind.dash ||
          right == _Kind.ideograph ||
          right == _Kind.object;
  }
}
