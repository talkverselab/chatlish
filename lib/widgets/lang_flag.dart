import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../theme/app_typography.dart';

/// Crisp circular flag rendered with [CustomPainter] (no asset/emoji deps),
/// so it looks identical on every platform incl. the web preview. Falls back
/// to a coloured initial chip for languages without a painter.
class LangFlag extends StatelessWidget {
  const LangFlag({super.key, required this.lang, this.size = 22, this.ring = true});

  final String lang; // 'ko','en','ja','zh','tw','vi','mn','id','gb','ca','au','th'
  final double size;
  final bool ring;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: ring
            ? Border.all(color: Colors.white, width: size > 26 ? 2 : 1.4)
            : null,
        boxShadow: ring
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.10),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                )
              ]
            : null,
      ),
      child: ClipOval(
        child: CustomPaint(
          painter: _FlagPainter(lang.toLowerCase()),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _FlagPainter extends CustomPainter {
  _FlagPainter(this.lang);
  final String lang;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final p = Paint()..isAntiAlias = true;
    void fill(Color c) => canvas.drawRect(Rect.fromLTWH(0, 0, w, h), p..color = c);
    void band(double y0, double y1, Color c) =>
        canvas.drawRect(Rect.fromLTWH(0, y0 * h, w, (y1 - y0) * h), p..color = c);

    switch (lang) {
      case 'ko':
        fill(Colors.white);
        canvas.drawCircle(Offset(w / 2, h / 2), w * 0.20, p..color = const Color(0xFFCD2E3A));
        canvas.drawCircle(
            Offset(w / 2, h / 2 + w * 0.10), w * 0.10, p..color = const Color(0xFF0047A0));
        break;
      case 'en':
      case 'us':
        fill(Colors.white);
        for (var i = 0; i < 13; i += 2) {
          band(i / 13, (i + 1) / 13, const Color(0xFFB22234));
        }
        canvas.drawRect(Rect.fromLTWH(0, 0, w * 0.42, h * 0.54),
            p..color = const Color(0xFF3C3B6E));
        break;
      case 'gb':
        fill(const Color(0xFF012169));
        p
          ..color = Colors.white
          ..strokeWidth = w * 0.16;
        canvas.drawLine(Offset.zero, Offset(w, h), p);
        canvas.drawLine(Offset(w, 0), Offset(0, h), p);
        p
          ..color = const Color(0xFFC8102E)
          ..strokeWidth = w * 0.16;
        canvas.drawLine(Offset(w / 2, 0), Offset(w / 2, h), p);
        canvas.drawLine(Offset(0, h / 2), Offset(w, h / 2), p);
        break;
      case 'ja':
        fill(Colors.white);
        canvas.drawCircle(Offset(w / 2, h / 2), w * 0.26, p..color = const Color(0xFFBC002D));
        break;
      case 'zh':
      case 'cn':
        fill(const Color(0xFFDE2910));
        _star(canvas, p, Offset(w * 0.26, h * 0.30), w * 0.12);
        break;
      case 'tw':
        fill(const Color(0xFFFE0000));
        canvas.drawRect(Rect.fromLTWH(0, 0, w * 0.55, h * 0.5),
            p..color = const Color(0xFF000095));
        _star(canvas, p..color = Colors.white, Offset(w * 0.27, h * 0.25), w * 0.16);
        break;
      case 'vi':
        fill(const Color(0xFFDA251D));
        _star(canvas, p..color = const Color(0xFFFFFF00), Offset(w / 2, h / 2), w * 0.22);
        break;
      case 'mn':
        band(0, 1 / 3, const Color(0xFFC4272E));
        band(1 / 3, 2 / 3, const Color(0xFF015197));
        band(2 / 3, 1, const Color(0xFFC4272E));
        break;
      case 'id':
        band(0, 0.5, const Color(0xFFFF0000));
        band(0.5, 1, Colors.white);
        break;
      case 'th':
        band(0, 1 / 6, const Color(0xFFA51931));
        band(1 / 6, 2 / 6, Colors.white);
        band(2 / 6, 4 / 6, const Color(0xFF2D2A4A));
        band(4 / 6, 5 / 6, Colors.white);
        band(5 / 6, 1, const Color(0xFFA51931));
        break;
      case 'ca':
        canvas.drawRect(Rect.fromLTWH(0, 0, w * 0.25, h), p..color = const Color(0xFFFF0000));
        canvas.drawRect(
            Rect.fromLTWH(w * 0.75, 0, w * 0.25, h), p..color = const Color(0xFFFF0000));
        canvas.drawRect(Rect.fromLTWH(w * 0.25, 0, w * 0.5, h), p..color = Colors.white);
        canvas.drawCircle(Offset(w / 2, h / 2), w * 0.13, p..color = const Color(0xFFFF0000));
        break;
      case 'au':
        fill(const Color(0xFF00008B));
        _star(canvas, p..color = Colors.white, Offset(w * 0.7, h * 0.62), w * 0.12);
        break;
      default:
        if (!_spec(canvas, size, p, _alias[lang] ?? lang)) _fallback(canvas, size, p);
    }
  }

  void _star(Canvas canvas, Paint p, Offset c, double r) {
    final path = Path();
    for (var i = 0; i < 5; i++) {
      final a = -math.pi / 2 + i * 4 * math.pi / 5;
      final o = i == 0 ? path.moveTo : path.lineTo;
      o(c.dx + r * math.cos(a), c.dy + r * math.sin(a));
    }
    path.close();
    canvas.drawPath(path, p..style = PaintingStyle.fill);
  }

  // 2026-11-24 언어 확장: 언어 코드 → 깃발 코드(없으면 코드 그대로).
  static const _alias = <String, String>{
    'fil': 'ph', 'hi': 'in', 'gu': 'in', 'kn': 'in', 'ml': 'in', 'mr': 'in', 'pa': 'in', 'ta': 'in', 'te': 'in',
    'bn': 'bd', 'ur': 'pk', 'ar-eg': 'eg', 'ar-sa': 'sa', 'fa': 'ir', 'he': 'il', 'sw-ke': 'ke', 'sw-tz': 'tz',
    'zu': 'za', 'fr-fr': 'fr', 'fr-ca': 'ca', 'es-mx': 'mx', 'pt-br': 'br', 'pt-pt': 'pt', 'ca-es': 'es-ct',
    'da': 'dk', 'sv': 'se', 'et': 'ee', 'uk': 'ua', 'cs': 'cz', 'sl': 'si', 'sr': 'rs', 'el': 'gr',
  };

  // 작은 원 안에서 알아볼 수 있을 만큼만 그린 깃발. 줄: h(가로띠)/v(세로띠)/x(북유럽 십자) + 색(+비중) 목록, 뒤에 문양.
  //   문양: c=가운데 원, l=왼쪽 원, t=왼쪽 삼각형, k=왼쪽 위 네모
  static const _specs = <String, String>{
    'ph': 'h 0038A8 CE1126|t FFFFFF', 'in': 'h FF9933 FFFFFF 138808|c 000080 .09', 'bd': 'h 006A4E|c F42A41 .24',
    'pk': 'v FFFFFF:1 01411C:3|c FFFFFF .15', 'eg': 'h CE1126 FFFFFF 000000|c C09300 .08', 'sa': 'h 006C35|c FFFFFF .12',
    'ir': 'h 239F40 FFFFFF DA0000|c DA0000 .08', 'il': 'h FFFFFF:3 0038B8:2 FFFFFF:8 0038B8:2 FFFFFF:3|c 0038B8 .10',
    'tr': 'h E30A17|c FFFFFF .20', 'ke': 'h 000000:6 FFFFFF:1 BB0000:6 FFFFFF:1 006600:6|c BB0000 .12',
    'tz': 'h 1EB53A:8 FCD116:1 000000:3 FCD116:1 00A3DD:8', 'za': 'h E03C31:7 FFFFFF:1 007749:5 FFFFFF:1 001489:7|t 000000',
    'de': 'h 000000 DD0000 FFCE00', 'fr': 'v 0055A4 FFFFFF EF4135', 'mx': 'v 006847 FFFFFF CE1126|c 8C6239 .08',
    'it': 'v 009246 FFFFFF CE2B37', 'br': 'h 009C3B|c FFDF00 .30|c 002776 .15', 'pt': 'v 006600:2 FF0000:3|l FFE900 .13',
    'nl': 'h AE1C28 FFFFFF 21468B', 'es-ct': 'h FCDD09 DA121A FCDD09 DA121A FCDD09 DA121A FCDD09 DA121A FCDD09',
    'dk': 'x C8102E FFFFFF', 'se': 'x 006AA7 FECC02', 'no': 'x BA0C2F FFFFFF 00205B', 'fi': 'x FFFFFF 003580',
    'is': 'x 02529C FFFFFF DC1E35', 'ee': 'h 0072CE 000000 FFFFFF', 'lv': 'h 9E3039:2 FFFFFF:1 9E3039:2',
    'lt': 'h FDB913 006A44 C1272D', 'ru': 'h FFFFFF 0039A6 D52B1E', 'ua': 'h 0057B7 FFD700', 'pl': 'h FFFFFF DC143C',
    'cz': 'h FFFFFF D7141A|t 11457E', 'sk': 'h FFFFFF 0B4EA2 EE1C25|l EE1C25 .12', 'si': 'h FFFFFF 005DA4 ED1C24',
    'hr': 'h FF0000 FFFFFF 171796|c FF0000 .11', 'rs': 'h C6363C 0C4076 FFFFFF|l EDB92E .10', 'bg': 'h FFFFFF 00966E D62612',
    'ro': 'v 002B7F FCD116 CE1126', 'hu': 'h CE2939 FFFFFF 477050',
    'gr': 'h 0D5EAF FFFFFF 0D5EAF FFFFFF 0D5EAF FFFFFF 0D5EAF FFFFFF 0D5EAF|k 0D5EAF',
  };

  static Color _hex(String s) => Color(0xFF000000 | int.parse(s, radix: 16));

  bool _spec(Canvas canvas, Size size, Paint p, String code) {
    final spec = _specs[code];
    if (spec == null) return false;
    final w = size.width, h = size.height;
    final parts = spec.split('|');
    final base = parts.first.split(' ');
    final kind = base.first, cols = base.sublist(1);
    if (kind == 'x') {
      canvas.drawRect(Rect.fromLTWH(0, 0, w, h), p..color = _hex(cols[0]));
      void cross(String c, double t) {
        canvas.drawRect(Rect.fromLTWH(w * 0.38 - w * t / 2, 0, w * t, h), p..color = _hex(c));
        canvas.drawRect(Rect.fromLTWH(0, h / 2 - h * t / 2, w, h * t), p..color = _hex(c));
      }
      cross(cols[1], 0.20);
      if (cols.length > 2) cross(cols[2], 0.09);
    } else {
      final ws = [for (final c in cols) c.contains(':') ? double.parse(c.split(':')[1]) : 1.0];
      final total = ws.fold<double>(0, (a, b) => a + b);
      var at = 0.0;
      for (var i = 0; i < cols.length; i++) {
        final f0 = at / total, f1 = (at + ws[i]) / total;
        canvas.drawRect(
            kind == 'h' ? Rect.fromLTWH(0, f0 * h, w, (f1 - f0) * h + 0.5) : Rect.fromLTWH(f0 * w, 0, (f1 - f0) * w + 0.5, h),
            p..color = _hex(cols[i].split(':').first));
        at += ws[i];
      }
    }
    for (final e in parts.skip(1)) {
      final a = e.split(' ');
      p.color = _hex(a[1]);
      switch (a[0]) {
        case 'c':
          canvas.drawCircle(Offset(w / 2, h / 2), w * double.parse(a[2]), p);
        case 'l':
          canvas.drawCircle(Offset(w * 0.36, h / 2), w * double.parse(a[2]), p);
        case 't':
          canvas.drawPath(Path()..moveTo(0, 0)..lineTo(w * 0.48, h / 2)..lineTo(0, h)..close(), p);
        case 'k':
          canvas.drawRect(Rect.fromLTWH(0, 0, w * 0.5, h * 5 / 9), p);
          p.color = Colors.white;
          canvas.drawRect(Rect.fromLTWH(w * 0.25 - w * 0.045, 0, w * 0.09, h * 5 / 9), p);
          canvas.drawRect(Rect.fromLTWH(0, h * 2.5 / 9 - h * 0.045, w * 0.5, h * 0.09), p);
      }
    }
    return true;
  }

  void _fallback(Canvas canvas, Size size, Paint p) {
    canvas.drawRect(
        Rect.fromLTWH(0, 0, size.width, size.height), p..color = const Color(0xFF6B7280));
  }

  @override
  bool shouldRepaint(covariant _FlagPainter old) => old.lang != lang;
}

/// Small labelled flag used on profile/community ("모국어 🇰🇷").
class LabeledFlag extends StatelessWidget {
  const LabeledFlag({super.key, required this.label, required this.lang, this.size = 26});
  final String label;
  final String lang;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label.toUpperCase(), style: AppType.micro),
        const SizedBox(height: 6),
        LangFlag(lang: lang, size: size),
      ],
    );
  }
}
