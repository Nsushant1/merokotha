import 'package:flutter_test/flutter_test.dart';

/// Automated WCAG 2.2 AA guard for the HamroKotha palette.
///
/// Pure-Dart relative-luminance math (same algorithm as
/// `contrast_check.dart`, whose full 20-pair table — including the known
/// gaps — is reported separately). Every pair asserted here must stay at
/// or above 4.5:1 for normal text; if a future change drops one, this test
/// fails before the regression ships.
///
/// Deliberately NOT asserted (documented design exceptions, see report):
/// - `inactive` on white (2.67) — inactive nav/dots; needs a design pass.
/// - white on brand-red `accent` CTA text (3.83) — brand identity.
/// - `grey400` body text (3.57) — being migrated to `grey600` per-screen.
/// - `warning` small text (3.64); `accentDark` on `accentLight` (4.41).
double _lin(int c) {
  final s = c / 255.0;
  if (s <= 0.04045) return s / 12.92;
  return _pow((s + 0.055) / 1.055, 2.4);
}

double _pow(double base, double exp) {
  var result = 1.0;
  var term = 1.0;
  for (var n = 1; n < 30; n++) {
    term *= exp * _ln(base) / n;
    result += term;
    if (term.abs() < 1e-12) break;
  }
  return result;
}

double _ln(double x) {
  var k = 0;
  while (x > 2.0) {
    x /= 2.0;
    k++;
  }
  while (x < 0.5) {
    x *= 2.0;
    k--;
  }
  final y = (x - 1) / (x + 1);
  final y2 = y * y;
  var sum = 0.0;
  var term = y;
  for (var n = 1; n < 20; n += 2) {
    sum += term / n;
    term *= y2;
  }
  return 2 * sum + k * 0.6931471805599453;
}

double _luminance(int rgb) =>
    0.2126 * _lin((rgb >> 16) & 0xFF) +
    0.7152 * _lin((rgb >> 8) & 0xFF) +
    0.0722 * _lin(rgb & 0xFF);

double _ratio(int fg, int bg) {
  final a = _luminance(fg);
  final b = _luminance(bg);
  return ((a > b ? a : b) + 0.05) / ((a > b ? b : a) + 0.05);
}

void main() {
  test('luminance math matches the sRGB reference points', () {
    expect(_ratio(0x000000, 0xFFFFFF), closeTo(21.0, 0.05));
    expect(_ratio(0xFFFFFF, 0xFFFFFF), closeTo(1.0, 0.001));
  });

  const pairs = <String, List<int>>{
    'grey900 on white': [0x12315A, 0xFFFFFF],
    'grey800 on white': [0x1E3A5F, 0xFFFFFF],
    'grey600 on white': [0x3A5A85, 0xFFFFFF],
    'grey600 on backgroundSecondary': [0x3A5A85, 0xF5F9FF],
    'primary on white': [0x0757B8, 0xFFFFFF],
    'white on primary': [0xFFFFFF, 0x0757B8],
    'accentDark on white': [0xD91424, 0xFFFFFF],
    'white on accentDark': [0xFFFFFF, 0xD91424],
    'success on white': [0x0E7A4F, 0xFFFFFF],
    'error on white': [0xD91424, 0xFFFFFF],
    'price on white': [0xD91424, 0xFFFFFF],
    'goldDark on gold': [0x7A1F0A, 0xFFC93C],
    'primaryDark on accentLight': [0x063B7A, 0xFFE8EA],
  };
  for (final entry in pairs.entries) {
    test('${entry.key} meets AA (4.5:1)', () {
      expect(_ratio(entry.value[0], entry.value[1]), greaterThanOrEqualTo(4.5));
    });
  }
}
