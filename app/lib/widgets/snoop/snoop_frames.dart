import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

/// Decorative frames shared by the collage editor and the single photo frame
/// tool. Everything is painted with Skia paths, so the same code produces the
/// small thumbnail, the live preview and the 2400 px export.
enum SnoopFrame {
  none,
  polaroid,
  classic,
  doubleLine,
  folded,
  tape,
  torn,
  postcard,
  film,
  confetti,
  balloons,
  bunting,
  streamers,
  candy,
  heartsCorner,
  heartsRain,
  lace,
  leaves,
  flowers,
  petals,
  monstera,
  ocean,
  sunset,
  neonPurple,
  neonCyan,
  neonPink,
  rainbow,
  sparkle,
  stars,
  christmas,
  snow,
  gold,
  lights,
}

class SnoopFrameGroup {
  const SnoopFrameGroup(this.name, this.frames);

  final String name;
  final List<SnoopFrame> frames;
}

const snoopFrameGroups = <SnoopFrameGroup>[
  SnoopFrameGroup('Clássicas', [
    SnoopFrame.polaroid,
    SnoopFrame.classic,
    SnoopFrame.doubleLine,
    SnoopFrame.folded,
    SnoopFrame.tape,
    SnoopFrame.torn,
    SnoopFrame.postcard,
    SnoopFrame.film,
  ]),
  SnoopFrameGroup('Festa', [
    SnoopFrame.confetti,
    SnoopFrame.balloons,
    SnoopFrame.bunting,
    SnoopFrame.streamers,
    SnoopFrame.candy,
  ]),
  SnoopFrameGroup('Amor', [
    SnoopFrame.heartsCorner,
    SnoopFrame.heartsRain,
    SnoopFrame.lace,
  ]),
  SnoopFrameGroup('Natureza', [
    SnoopFrame.leaves,
    SnoopFrame.flowers,
    SnoopFrame.petals,
    SnoopFrame.monstera,
    SnoopFrame.ocean,
    SnoopFrame.sunset,
  ]),
  SnoopFrameGroup('Neon', [
    SnoopFrame.neonPurple,
    SnoopFrame.neonCyan,
    SnoopFrame.neonPink,
    SnoopFrame.rainbow,
    SnoopFrame.sparkle,
    SnoopFrame.stars,
  ]),
  SnoopFrameGroup('Datas', [
    SnoopFrame.christmas,
    SnoopFrame.snow,
    SnoopFrame.gold,
    SnoopFrame.lights,
  ]),
];

const _names = <SnoopFrame, String>{
  SnoopFrame.none: 'Nenhuma',
  SnoopFrame.polaroid: 'Polaroid',
  SnoopFrame.classic: 'Clássica',
  SnoopFrame.doubleLine: 'Filete duplo',
  SnoopFrame.folded: 'Cantos dobrados',
  SnoopFrame.tape: 'Fita adesiva',
  SnoopFrame.torn: 'Papel rasgado',
  SnoopFrame.postcard: 'Postal',
  SnoopFrame.film: 'Filme 35 mm',
  SnoopFrame.confetti: 'Confete',
  SnoopFrame.balloons: 'Balões',
  SnoopFrame.bunting: 'Bandeirolas',
  SnoopFrame.streamers: 'Serpentina',
  SnoopFrame.candy: 'Listras',
  SnoopFrame.heartsCorner: 'Corações',
  SnoopFrame.heartsRain: 'Chuva de amor',
  SnoopFrame.lace: 'Renda',
  SnoopFrame.leaves: 'Folhas',
  SnoopFrame.flowers: 'Flores',
  SnoopFrame.petals: 'Pétalas',
  SnoopFrame.monstera: 'Tropical',
  SnoopFrame.ocean: 'Ondas',
  SnoopFrame.sunset: 'Pôr do sol',
  SnoopFrame.neonPurple: 'Neon roxo',
  SnoopFrame.neonCyan: 'Neon ciano',
  SnoopFrame.neonPink: 'Neon rosa',
  SnoopFrame.rainbow: 'Arco-íris',
  SnoopFrame.sparkle: 'Brilhos',
  SnoopFrame.stars: 'Estrelas',
  SnoopFrame.christmas: 'Natal',
  SnoopFrame.snow: 'Neve',
  SnoopFrame.gold: 'Ouro',
  SnoopFrame.lights: 'Luzes',
};

const _hints = <SnoopFrame, String>{
  SnoopFrame.none: 'Sem moldura.',
  SnoopFrame.polaroid: 'Papel branco largo, com faixa grande embaixo.',
  SnoopFrame.classic: 'Filete branco fino em toda a volta.',
  SnoopFrame.doubleLine: 'Filete branco com um segundo fio dourado.',
  SnoopFrame.folded: 'Cantos dobrados como papel de scrapbook.',
  SnoopFrame.tape: 'Fita adesiva segurando a foto nos cantos.',
  SnoopFrame.torn: 'Borda de papel rasgado, estilo diário.',
  SnoopFrame.postcard: 'Moldura de postal, com selo e linha pontilhada.',
  SnoopFrame.film: 'Fotograma de filme, com perfurações.',
  SnoopFrame.confetti: 'Confete colorido caindo pelas bordas.',
  SnoopFrame.balloons: 'Balões de festa nos cantos.',
  SnoopFrame.bunting: 'Bandeirolas penduradas no topo.',
  SnoopFrame.streamers: 'Serpentinas enroladas nos cantos.',
  SnoopFrame.candy: 'Listras diagonais nas laterais.',
  SnoopFrame.heartsCorner: 'Corações nos cantos.',
  SnoopFrame.heartsRain: 'Corações pequenos espalhados.',
  SnoopFrame.lace: 'Borda de renda ondulada.',
  SnoopFrame.leaves: 'Folhas verdes nos cantos.',
  SnoopFrame.flowers: 'Flores delicadas nas bordas.',
  SnoopFrame.petals: 'Pétalas caindo.',
  SnoopFrame.monstera: 'Folhas tropicais grandes.',
  SnoopFrame.ocean: 'Ondas do mar em volta.',
  SnoopFrame.sunset: 'Degradê quente de pôr do sol.',
  SnoopFrame.neonPurple: 'Contorno neon roxo com brilho.',
  SnoopFrame.neonCyan: 'Contorno neon ciano com brilho.',
  SnoopFrame.neonPink: 'Contorno neon rosa com brilho.',
  SnoopFrame.rainbow: 'Borda em degradê de arco-íris.',
  SnoopFrame.sparkle: 'Brilhos cintilantes pelo quadro.',
  SnoopFrame.stars: 'Estrelas douradas nos cantos.',
  SnoopFrame.christmas: 'Guirlanda e bolas de Natal.',
  SnoopFrame.snow: 'Flocos de neve na borda.',
  SnoopFrame.gold: 'Moldura dourada dupla, bem elegante.',
  SnoopFrame.lights: 'Pisca-pisca aceso no topo.',
};

String snoopFrameName(SnoopFrame frame) => _names[frame] ?? 'Moldura';

String snoopFrameHint(SnoopFrame frame) => _hints[frame] ?? '';

/// How much of the photo the frame eats, as a fraction of the shortest side.
class SnoopFrameInset {
  const SnoopFrameInset(this.side, [this.bottom]);

  final double side;

  /// Extra space at the bottom (polaroid band, postal caption).
  final double? bottom;
}

SnoopFrameInset snoopFrameInset(SnoopFrame frame) {
  switch (frame) {
    case SnoopFrame.none:
      return const SnoopFrameInset(0);
    case SnoopFrame.polaroid:
      return const SnoopFrameInset(.052, .16);
    case SnoopFrame.classic:
      return const SnoopFrameInset(.034);
    case SnoopFrame.doubleLine:
      return const SnoopFrameInset(.042);
    case SnoopFrame.postcard:
      return const SnoopFrameInset(.055, .05);
    case SnoopFrame.film:
      return const SnoopFrameInset(.045, .045);
    case SnoopFrame.gold:
      return const SnoopFrameInset(.045);
    case SnoopFrame.lace:
      return const SnoopFrameInset(.030);
    // decoration only: the photo reaches the canvas edges and the art sits on
    // top of it, so no paper margin is left around the picture
    case SnoopFrame.neonPurple:
    case SnoopFrame.neonCyan:
    case SnoopFrame.neonPink:
    case SnoopFrame.rainbow:
    case SnoopFrame.sparkle:
    case SnoopFrame.stars:
    case SnoopFrame.confetti:
    case SnoopFrame.heartsRain:
    case SnoopFrame.heartsCorner:
    case SnoopFrame.petals:
    case SnoopFrame.flowers:
    case SnoopFrame.leaves:
    case SnoopFrame.monstera:
    case SnoopFrame.bunting:
    case SnoopFrame.streamers:
    case SnoopFrame.balloons:
    case SnoopFrame.lights:
      return const SnoopFrameInset(0);
    default:
      return const SnoopFrameInset(.022);
  }
}

// ------------------------------------------------------------- primitives

Path _heartPath(Offset c, double r) {
  final p = Path();
  p.moveTo(c.dx, c.dy + r * .85);
  p.cubicTo(c.dx - r * 1.45, c.dy - r * .30, c.dx - r * .62, c.dy - r * 1.08, c.dx, c.dy - r * .34);
  p.cubicTo(c.dx + r * .62, c.dy - r * 1.08, c.dx + r * 1.45, c.dy - r * .30, c.dx, c.dy + r * .85);
  p.close();
  return p;
}

Path _starPath(Offset c, double r, {int points = 5, double inner = .44, double rotation = -math.pi / 2}) {
  final p = Path();
  for (var i = 0; i < points * 2; i++) {
    final radius = i.isEven ? r : r * inner;
    final a = rotation + i * math.pi / points;
    final x = c.dx + math.cos(a) * radius;
    final y = c.dy + math.sin(a) * radius;
    if (i == 0) {
      p.moveTo(x, y);
    } else {
      p.lineTo(x, y);
    }
  }
  p.close();
  return p;
}

Path _leafPath(Offset c, double len, double angle, double width) {
  final p = Path();
  final dx = math.cos(angle), dy = math.sin(angle);
  final nx = -dy, ny = dx;
  final tip = Offset(c.dx + dx * len, c.dy + dy * len);
  final base = Offset(c.dx - dx * len * .35, c.dy - dy * len * .35);
  p.moveTo(base.dx, base.dy);
  p.quadraticBezierTo(
    c.dx + nx * width + dx * len * .35,
    c.dy + ny * width + dy * len * .35,
    tip.dx,
    tip.dy,
  );
  p.quadraticBezierTo(
    c.dx - nx * width + dx * len * .35,
    c.dy - ny * width + dy * len * .35,
    base.dx,
    base.dy,
  );
  p.close();
  return p;
}

void _flower(Canvas canvas, Offset c, double r, Color petal, Color core, {int petals = 6, double rotation = 0}) {
  final paint = Paint()..color = petal;
  for (var i = 0; i < petals; i++) {
    final a = rotation + i * 2 * math.pi / petals;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(c.dx + math.cos(a) * r * .62, c.dy + math.sin(a) * r * .62),
        width: r * 1.15,
        height: r * .78,
      ),
      paint,
    );
  }
  canvas.drawCircle(c, r * .42, Paint()..color = core);
}

void _glowRect(Canvas canvas, RRect rr, Color color, double width) {
  canvas.drawRRect(
    rr,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..color = color.withValues(alpha: .55)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, width * 1.35),
  );
  canvas.drawRRect(
    rr,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width * .55
      ..color = color,
  );
  canvas.drawRRect(
    rr.deflate(width * .1),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width * .22
      ..color = Color.lerp(color, Colors.white, .65)!,
  );
}

Rect _padded(Rect rect, double inset) => Rect.fromLTRB(rect.left + inset, rect.top + inset, rect.right - inset, rect.bottom - inset);

// ---------------------------------------------------------------- painter

void _mat(Canvas canvas, Size size, Rect photo, Color color, {double radius = 0}) {
  final path = Path()
    ..fillType = PathFillType.evenOdd
    ..addRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)))
    ..addRect(photo);
  canvas.drawPath(path, Paint()..color = color);
}

void _hairline(Canvas canvas, Rect rect, double width, Color color, {double radius = 0}) {
  canvas.drawRRect(
    RRect.fromRectAndRadius(rect, Radius.circular(radius)),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..color = color,
  );
}

void _tapeStrip(Canvas canvas, Offset centre, double angle, double width, {Color color = const Color(0xB3F2F0E8)}) {
  final rect = Rect.fromCenter(center: Offset.zero, width: width, height: width * .30);
  canvas.save();
  canvas.translate(centre.dx, centre.dy);
  canvas.rotate(angle);
  canvas.drawRect(rect, Paint()..color = color);
  canvas.drawRect(rect.deflate(width * .012), Paint()..color = const Color(0x40FFFFFF));
  final edge = Paint()
    ..color = const Color(0x33000000)
    ..strokeWidth = math.max(1, width * .006);
  canvas.drawLine(rect.bottomLeft, rect.bottomRight, edge);
  canvas.drawLine(rect.topRight, rect.bottomRight, edge);
  canvas.restore();
}

void _foldCorner(Canvas canvas, Size size, {required bool topLeft}) {
  final w = size.width, h = size.height;
  final k = math.min(w, h) * .085;
  final path = Path();
  if (topLeft) {
    path
      ..moveTo(0, 0)
      ..lineTo(k, 0)
      ..lineTo(0, k)
      ..close();
  } else {
    path
      ..moveTo(w, 0)
      ..lineTo(w - k, 0)
      ..lineTo(w, k)
      ..close();
  }
  canvas.drawPath(path, Paint()..color = const Color(0xFFF4F1EA));
  final inner = Path();
  if (topLeft) {
    inner
      ..moveTo(k, 0)
      ..lineTo(0, k)
      ..lineTo(k * .42, k * .42)
      ..close();
  } else {
    inner
      ..moveTo(w - k, 0)
      ..lineTo(w, k)
      ..lineTo(w - k * .42, k * .42)
      ..close();
  }
  canvas.drawPath(inner, Paint()..color = const Color(0x1F000000));
  final bottom = Path()
    ..moveTo(w, h)
    ..lineTo(w - k, h)
    ..lineTo(w, h - k)
    ..close();
  canvas.drawPath(bottom, Paint()..color = const Color(0xFFF4F1EA));
  final fold = Path()
    ..moveTo(w - k, h)
    ..lineTo(w, h - k)
    ..lineTo(w - k * .42, h - k * .42)
    ..close();
  canvas.drawPath(fold, Paint()..color = const Color(0x1F000000));
}

void _snowflake(Canvas canvas, Offset c, double r, Color color, {double stroke = 1}) {
  final paint = Paint()
    ..color = color
    ..strokeWidth = math.max(.6, r * .10 * stroke)
    ..strokeCap = StrokeCap.round
    ..style = PaintingStyle.stroke;
  for (var i = 0; i < 6; i++) {
    final a = i * math.pi / 3;
    final tip = Offset(c.dx + math.cos(a) * r, c.dy + math.sin(a) * r);
    canvas.drawLine(c, tip, paint);
    final mid = Offset(c.dx + math.cos(a) * r * .62, c.dy + math.sin(a) * r * .62);
    for (final side in [-.7, .7]) {
      final ba = a + side;
      canvas.drawLine(mid, Offset(mid.dx + math.cos(ba) * r * .3, mid.dy + math.sin(ba) * r * .3), paint);
    }
  }
}

/// Paints [frame] on top of the artwork already drawn in [size].
///
/// [inner] is the rectangle occupied by the photo in the single photo tool;
/// mat frames (polaroid, postal, filme) fill the space around it. The collage
/// leaves it null and the frame just decorates the canvas edges.
void paintSnoopFrame(Canvas canvas, Size size, SnoopFrame frame, {Rect? inner}) {
  if (frame == SnoopFrame.none) return;
  final w = size.width, h = size.height;
  final u = math.min(w, h);
  final photo = inner ?? (Offset.zero & size);
  canvas.save();
  canvas.clipRect(Offset.zero & size);
  switch (frame) {
    case SnoopFrame.none:
      break;
    case SnoopFrame.polaroid:
      _mat(canvas, size, photo, const Color(0xFFFDFDFB));
      canvas.drawRect(
        Rect.fromLTRB(photo.left, photo.bottom, photo.right, h),
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(0, photo.bottom),
            Offset(0, h),
            [const Color(0x18000000), const Color(0x00000000)],
          ),
      );
      _hairline(canvas, photo.deflate(u * .006), math.max(1, u * .0022), const Color(0x1A000000));
      break;
    case SnoopFrame.classic:
      _mat(canvas, size, photo, const Color(0xFFFDFDFB));
      _hairline(canvas, photo, math.max(1, u * .0035), const Color(0x22000000));
      break;
    case SnoopFrame.doubleLine:
      _mat(canvas, size, photo, const Color(0xFFFBF9F2));
      _hairline(canvas, photo.deflate(u * .004), math.max(1, u * .0035), const Color(0xFFB8952F));
      _hairline(canvas, _padded(photo, -u * .018), math.max(1, u * .0016), const Color(0x55B8952F));
      break;
    case SnoopFrame.folded:
      _foldCorner(canvas, size, topLeft: true);
      _foldCorner(canvas, size, topLeft: false);
      break;
    case SnoopFrame.tape:
      _tapeStrip(canvas, Offset(w * .16, h * .06), -.42, w * .30);
      _tapeStrip(canvas, Offset(w * .84, h * .05), .36, w * .30);
      _tapeStrip(canvas, Offset(w * .58, h * .96), .06, w * .26);
      break;
    case SnoopFrame.torn:
      _tornEdge(canvas, size, photo, u);
      break;
    case SnoopFrame.postcard:
      _postcard(canvas, size, photo, u);
      break;
    case SnoopFrame.film:
      _film(canvas, size, photo, u);
      break;
    case SnoopFrame.confetti:
      _confetti(canvas, size, photo, u);
      break;
    case SnoopFrame.balloons:
      _balloons(canvas, size, u);
      break;
    case SnoopFrame.bunting:
      _bunting(canvas, size, u);
      break;
    case SnoopFrame.streamers:
      _streamers(canvas, size, u);
      break;
    case SnoopFrame.candy:
      _candy(canvas, size, photo, u);
      break;
    case SnoopFrame.heartsCorner:
      _heartsCorner(canvas, size, u);
      break;
    case SnoopFrame.heartsRain:
      _heartsRain(canvas, size, u);
      break;
    case SnoopFrame.lace:
      _lace(canvas, size, photo, u);
      break;
    case SnoopFrame.leaves:
      _leafCluster(canvas, Offset(0, 0), u * .34, 0, u);
      _leafCluster(canvas, Offset(w, h), u * .34, math.pi, u);
      _leafCluster(canvas, Offset(w, 0), u * .24, math.pi / 2, u, mirror: true);
      break;
    case SnoopFrame.flowers:
      _flowerBorder(canvas, size, u);
      break;
    case SnoopFrame.petals:
      _petals(canvas, size, u);
      break;
    case SnoopFrame.monstera:
      _monstera(canvas, size, u);
      break;
    case SnoopFrame.ocean:
      _ocean(canvas, size, u);
      break;
    case SnoopFrame.sunset:
      _sunset(canvas, size, photo);
      break;
    case SnoopFrame.neonPurple:
      _glowRect(canvas, RRect.fromRectAndRadius(photo.deflate(u * .016), Radius.circular(u * .035)), const Color(0xFFA855F7), u * .016);
      break;
    case SnoopFrame.neonCyan:
      _glowRect(canvas, RRect.fromRectAndRadius(photo.deflate(u * .016), Radius.circular(u * .035)), const Color(0xFF22D3EE), u * .016);
      break;
    case SnoopFrame.neonPink:
      _glowRect(canvas, RRect.fromRectAndRadius(photo.deflate(u * .016), Radius.circular(u * .035)), const Color(0xFFF472B6), u * .016);
      break;
    case SnoopFrame.rainbow:
      _rainbow(canvas, photo, u);
      break;
    case SnoopFrame.sparkle:
      _sparkles(canvas, size, u);
      break;
    case SnoopFrame.stars:
      _goldStars(canvas, size, u);
      break;
    case SnoopFrame.christmas:
      _christmas(canvas, size, u);
      break;
    case SnoopFrame.snow:
      _snow(canvas, size, u);
      break;
    case SnoopFrame.gold:
      _gold(canvas, size, photo, u);
      break;
    case SnoopFrame.lights:
      _lights(canvas, size, u);
      break;
  }
  canvas.restore();
}

// ------------------------------------------------------------- decorations

const _confettiColors = <Color>[
  Color(0xFFF87171),
  Color(0xFFFBBF24),
  Color(0xFF34D399),
  Color(0xFF60A5FA),
  Color(0xFFA78BFA),
  Color(0xFFF472B6),
];

void _tornEdge(Canvas canvas, Size size, Rect photo, double u) {
  final rng = math.Random(11);
  final band = u * .034;
  final path = Path()..addRect(Offset.zero & size);
  final inner = Path();
  final pad = band * .55;
  void walk(Offset from, Offset to, Offset outward, int steps) {
    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      final p = Offset.lerp(from, to, t)!;
      final jitter = (rng.nextDouble() - .5) * pad;
      final x = p.dx + outward.dx * jitter;
      final y = p.dy + outward.dy * jitter;
      if (i == 0) {
        inner.moveTo(x, y);
      } else {
        inner.lineTo(x, y);
      }
    }
  }
  final l = photo.left, t = photo.top, r = photo.right, b = photo.bottom;
  walk(Offset(l, t), Offset(r, t), const Offset(0, 1), 26);
  walk(Offset(r, t), Offset(r, b), const Offset(-1, 0), 26);
  walk(Offset(r, b), Offset(l, b), const Offset(0, -1), 26);
  walk(Offset(l, b), Offset(l, t), const Offset(1, 0), 26);
  inner.close();
  final torn = Path.combine(PathOperation.difference, path, inner);
  canvas.drawPath(torn, Paint()..color = const Color(0xFFFBF8F2));
  canvas.drawPath(
    inner,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1, u * .0022)
      ..color = const Color(0x33000000),
  );
}

void _postcard(Canvas canvas, Size size, Rect photo, double u) {
  _mat(canvas, size, photo, const Color(0xFFFDFBF5));
  final dashed = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = math.max(1, u * .003)
    ..color = const Color(0xFFD0455C);
  var x = photo.left;
  while (x < photo.right) {
    canvas.drawLine(Offset(x, photo.top - u * .016), Offset(math.min(x + u * .022, photo.right), photo.top - u * .016), dashed);
    canvas.drawLine(Offset(x, photo.bottom + u * .016), Offset(math.min(x + u * .022, photo.right), photo.bottom + u * .016), dashed);
    x += u * .04;
  }
  var y = photo.top;
  while (y < photo.bottom) {
    canvas.drawLine(Offset(photo.left - u * .016, y), Offset(photo.left - u * .016, math.min(y + u * .022, photo.bottom)), dashed);
    canvas.drawLine(Offset(photo.right + u * .016, y), Offset(photo.right + u * .016, math.min(y + u * .022, photo.bottom)), dashed);
    y += u * .04;
  }
  final stamp = Rect.fromLTWH(photo.right - u * .19, photo.top + u * .012, u * .17, u * .14);
  canvas.drawRect(stamp, Paint()..color = const Color(0xFFF7F1E4));
  canvas.drawRect(
    stamp,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1, u * .003)
      ..color = const Color(0xFFC9B48A),
  );
  canvas.drawRect(stamp.deflate(u * .012), Paint()..color = const Color(0xFFEBD9B4));
  canvas.drawPath(
    _starPath(stamp.center + Offset(0, u * .004), u * .042, points: 5, inner: .46),
    Paint()..color = const Color(0xFFB48A3C),
  );
  final mark = Offset(stamp.left - u * .05, stamp.top + u * .02);
  canvas.drawCircle(
    mark,
    u * .036,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1, u * .0026)
      ..color = const Color(0x88563046),
  );
  final wave = Path()..moveTo(mark.dx - u * .028, mark.dy);
  for (var i = 0; i < 4; i++) {
    wave.quadraticBezierTo(mark.dx - u * .028 + u * .014 * (i + .5), mark.dy + u * .012, mark.dx - u * .028 + u * .014 * (i + 1), mark.dy);
  }
  canvas.drawPath(
    wave,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1, u * .0022)
      ..color = const Color(0x88563046),
  );
}

void _film(Canvas canvas, Size size, Rect photo, double u) {
  _mat(canvas, size, photo, const Color(0xFF16161A));
  final hole = Paint()..color = const Color(0xFFF3F1EA);
  final holeW = u * .034, holeH = u * .024, gap = u * .052;
  final topY = photo.top - holeH - u * .012;
  final bottomY = photo.bottom + u * .012;
  for (var x = photo.left + u * .01; x < photo.right - holeW; x += gap) {
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, topY, holeW, holeH), Radius.circular(holeH * .3)), hole);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, bottomY, holeW, holeH), Radius.circular(holeH * .3)), hole);
  }
  _hairline(canvas, photo.deflate(u * .002), math.max(1, u * .0016), const Color(0x33FFFFFF));
}

void _confetti(Canvas canvas, Size size, Rect photo, double u) {
  final rng = math.Random(23);
  final band = u * .085;
  for (var i = 0; i < 90; i++) {
    final t = rng.nextDouble() * 4;
    double x, y;
    if (t < 1) {
      x = rng.nextDouble() * size.width;
      y = rng.nextDouble() * band;
    } else if (t < 2) {
      x = rng.nextDouble() * size.width;
      y = size.height - rng.nextDouble() * band;
    } else if (t < 3) {
      x = rng.nextDouble() * band;
      y = rng.nextDouble() * size.height;
    } else {
      x = size.width - rng.nextDouble() * band;
      y = rng.nextDouble() * size.height;
    }
    final color = _confettiColors[rng.nextInt(_confettiColors.length)];
    final s = u * (.008 + rng.nextDouble() * .016);
    final kind = rng.nextInt(3);
    final paint = Paint()..color = color;
    if (kind == 0) {
      canvas.drawCircle(Offset(x, y), s * .55, paint);
    } else if (kind == 1) {
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(rng.nextDouble() * math.pi);
      canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: s, height: s * .52), paint);
      canvas.restore();
    } else {
      canvas.drawPath(_starPath(Offset(x, y), s * .8, points: 4, inner: .3, rotation: rng.nextDouble()), paint);
    }
  }
}

void _balloon(Canvas canvas, Offset c, double r, Color color, {double angle = 0}) {
  canvas.save();
  canvas.translate(c.dx, c.dy);
  canvas.rotate(angle);
  final body = Rect.fromCenter(center: Offset.zero, width: r * 1.7, height: r * 2.1);
  canvas.drawOval(body, Paint()..color = color);
  canvas.drawOval(
    Rect.fromCenter(center: Offset(-r * .35, -r * .45), width: r * .55, height: r * .8),
    Paint()..color = Colors.white.withValues(alpha: .35),
  );
  final knot = Path()
    ..moveTo(-r * .16, r * 1.0)
    ..lineTo(r * .16, r * 1.0)
    ..lineTo(0, r * 1.28)
    ..close();
  canvas.drawPath(knot, Paint()..color = color);
  final string = Path()..moveTo(0, r * 1.28);
  string.cubicTo(r * .30, r * 1.9, -r * .30, r * 2.4, r * .10, r * 3.1);
  canvas.drawPath(
    string,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1, r * .035)
      ..color = Colors.white.withValues(alpha: .5),
  );
  canvas.restore();
}

void _balloons(Canvas canvas, Size size, double u) {
  final w = size.width, h = size.height;
  _balloon(canvas, Offset(w * .075, h * .10), u * .042, const Color(0xFFF472B6), angle: -.18);
  _balloon(canvas, Offset(w * .155, h * .075), u * .032, const Color(0xFF60A5FA), angle: .12);
  _balloon(canvas, Offset(w * .92, h * .11), u * .038, const Color(0xFFFBBF24), angle: .2);
  _balloon(canvas, Offset(w * .90, h * .88), u * .030, const Color(0xFF34D399), angle: math.pi);
}

void _bunting(Canvas canvas, Size size, double u) {
  final w = size.width, h = size.height;
  final rope = Path()
    ..moveTo(-u * .02, h * .028)
    ..quadraticBezierTo(w * .5, h * .088, w + u * .02, h * .030);
  canvas.drawPath(
    rope,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.2, u * .0045)
      ..color = const Color(0xFFE7E2D6),
  );
  const colors = [Color(0xFFF87171), Color(0xFFFBBF24), Color(0xFF34D399), Color(0xFF60A5FA), Color(0xFFA78BFA)];
  const flags = 9;
  for (var i = 0; i < flags; i++) {
    final t = (i + .5) / flags;
    final x = t * w;
    final y = (1 - t) * (1 - t) * h * .028 + 2 * (1 - t) * t * h * .058 + t * t * h * .030;
    final fw = u * .075, fh = u * .085;
    final path = Path()
      ..moveTo(x - fw / 2, y)
      ..lineTo(x + fw / 2, y)
      ..lineTo(x, y + fh)
      ..close();
    canvas.drawPath(path, Paint()..color = colors[i % colors.length]);
  }
}

void _streamers(Canvas canvas, Size size, double u) {
  final w = size.width, h = size.height;
  final specs = <(double, double, double, Color)>[
    (0, 0, 0, const Color(0xFFF472B6)),
    (w, h, math.pi, const Color(0xFF60A5FA)),
    (w, 0, math.pi / 2, const Color(0xFFFBBF24)),
  ];
  for (final spec in specs) {
    canvas.save();
    canvas.translate(spec.$1, spec.$2);
    canvas.rotate(spec.$3);
    final path = Path()..moveTo(0, 0);
    final step = u * .05;
    for (var i = 0; i < 9; i++) {
      final x = (i + 1) * step;
      final y = math.sin(i * .9) * u * .028 + i * u * .008;
      path.quadraticBezierTo(x - step * .5, y + u * .03, x, y);
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = u * .012
        ..strokeCap = StrokeCap.round
        ..color = spec.$4,
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = u * .0045
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: .5),
    );
    canvas.restore();
  }
}

void _candy(Canvas canvas, Size size, Rect photo, double u) {
  final path = Path()
    ..fillType = PathFillType.evenOdd
    ..addRect(Offset.zero & size)
    ..addRect(photo);
  canvas.save();
  canvas.clipPath(path);
  final stripe = u * .045;
  for (var x = -size.height; x < size.width + size.height; x += stripe * 2) {
    final p = Path()
      ..moveTo(x, size.height + u)
      ..lineTo(x + stripe, size.height + u)
      ..lineTo(x + stripe + size.height, -u)
      ..lineTo(x + size.height, -u)
      ..close();
    canvas.drawPath(p, Paint()..color = const Color(0xFFF9A8D4));
  }
  canvas.restore();
  _hairline(canvas, photo, math.max(1, u * .003), const Color(0x22000000));
}

void _heartsCorner(Canvas canvas, Size size, double u) {
  final w = size.width, h = size.height;
  void heart(Offset c, double r, Color color, double angle) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(angle);
    canvas.drawPath(_heartPath(Offset.zero, r), Paint()..color = color);
    canvas.restore();
  }
  heart(Offset(w * .055, h * .055), u * .075, const Color(0xFFF472B6), -.22);
  heart(Offset(w * .135, h * .105), u * .042, const Color(0xFFFB7185), .18);
  heart(Offset(w * .045, h * .145), u * .030, const Color(0xFFFBCFE8), -.1);
  heart(Offset(w * .945, h * .945), u * .070, const Color(0xFFF472B6), .18);
  heart(Offset(w * .865, h * .895), u * .038, const Color(0xFFFB7185), -.2);
  heart(Offset(w * .955, h * .855), u * .028, const Color(0xFFFBCFE8), .1);
}

void _heartsRain(Canvas canvas, Size size, double u) {
  final rng = math.Random(5);
  const palette = [Color(0xFFF472B6), Color(0xFFFB7185), Color(0xFFF9A8D4), Color(0xFFFFE4E6)];
  final band = u * .075;
  for (var i = 0; i < 46; i++) {
    final t = rng.nextDouble() * 4;
    double x, y;
    if (t < 1) {
      x = rng.nextDouble() * size.width;
      y = rng.nextDouble() * band;
    } else if (t < 2) {
      x = rng.nextDouble() * size.width;
      y = size.height - rng.nextDouble() * band;
    } else if (t < 3) {
      x = rng.nextDouble() * band;
      y = rng.nextDouble() * size.height;
    } else {
      x = size.width - rng.nextDouble() * band;
      y = rng.nextDouble() * size.height;
    }
    final r = u * (.010 + rng.nextDouble() * .016);
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate((rng.nextDouble() - .5) * 1.2);
    canvas.drawPath(_heartPath(Offset.zero, r), Paint()..color = palette[rng.nextInt(palette.length)]);
    canvas.restore();
  }
}

void _lace(Canvas canvas, Size size, Rect photo, double u) {
  _mat(canvas, size, photo, const Color(0xFFFCFAF5));
  final step = u * .048, r = u * .026;
  final paint = Paint()..color = const Color(0xFFFCFAF5);
  final edge = Paint()
    ..color = const Color(0x1F000000)
    ..style = PaintingStyle.stroke
    ..strokeWidth = math.max(1, u * .0018);
  for (var x = photo.left + r; x <= photo.right - r * .4; x += step) {
    canvas.drawCircle(Offset(x, photo.top - r * .35), r, paint);
    canvas.drawCircle(Offset(x, photo.bottom + r * .35), r, paint);
  }
  for (var y = photo.top + r; y <= photo.bottom - r * .4; y += step) {
    canvas.drawCircle(Offset(photo.left - r * .35, y), r, paint);
    canvas.drawCircle(Offset(photo.right + r * .35, y), r, paint);
  }
  canvas.drawRect(photo, edge);
}

void _leafCluster(Canvas canvas, Offset anchor, double size, double angle, double u, {bool mirror = false}) {
  canvas.save();
  canvas.translate(anchor.dx, anchor.dy);
  canvas.rotate(angle);
  const greens = [Color(0xFF2F7D4F), Color(0xFF3F9D62), Color(0xFF6BBF7B)];
  for (var i = 0; i < 3; i++) {
    final a = math.pi * .25 + i * math.pi * .22 + (mirror ? .1 : 0);
    final len = size * (1 - i * .16);
    final c = Offset(math.cos(a) * len * .35, math.sin(a) * len * .35);
    final leaf = _leafPath(c, len, a, len * .30);
    canvas.drawPath(leaf, Paint()..color = greens[i % greens.length]);
    canvas.drawPath(
      Path()
        ..moveTo(c.dx - math.cos(a) * len * .3, c.dy - math.sin(a) * len * .3)
        ..lineTo(c.dx + math.cos(a) * len * .8, c.dy + math.sin(a) * len * .8),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1, u * .0022)
        ..color = Colors.white.withValues(alpha: .28),
    );
  }
  canvas.restore();
}

void _flowerBorder(Canvas canvas, Size size, double u) {
  final w = size.width, h = size.height;
  const petals = [Color(0xFFF9A8D4), Color(0xFFFDE68A), Color(0xFFBFDBFE), Color(0xFFFBCFE8)];
  final spots = <Offset>[
    Offset(w * .06, h * .06),
    Offset(w * .94, h * .07),
    Offset(w * .05, h * .94),
    Offset(w * .95, h * .93),
    Offset(w * .5, h * .025),
    Offset(w * .5, h * .975),
  ];
  for (var i = 0; i < spots.length; i++) {
    _flower(
      canvas,
      spots[i],
      u * (i < 4 ? .052 : .038),
      petals[i % petals.length],
      const Color(0xFFFBBF24),
      rotation: i * .6,
    );
  }
}

void _petals(Canvas canvas, Size size, double u) {
  final rng = math.Random(31);
  const palette = [Color(0xFFFBCFE8), Color(0xFFF9A8D4), Color(0xFFFDE68A), Color(0xFFFFE4E6)];
  final band = u * .085;
  for (var i = 0; i < 40; i++) {
    final t = rng.nextDouble() * 4;
    double x, y;
    if (t < 1) {
      x = rng.nextDouble() * size.width;
      y = rng.nextDouble() * band;
    } else if (t < 2) {
      x = rng.nextDouble() * size.width;
      y = size.height - rng.nextDouble() * band;
    } else if (t < 3) {
      x = rng.nextDouble() * band;
      y = rng.nextDouble() * size.height;
    } else {
      x = size.width - rng.nextDouble() * band;
      y = rng.nextDouble() * size.height;
    }
    final len = u * (.018 + rng.nextDouble() * .022);
    canvas.drawPath(
      _leafPath(Offset(x, y), len, rng.nextDouble() * math.pi * 2, len * .34),
      Paint()..color = palette[rng.nextInt(palette.length)],
    );
  }
}

void _monstera(Canvas canvas, Size size, double u) {
  final w = size.width, h = size.height;
  void bigLeaf(Offset c, double len, double angle, Color color) {
    final leaf = _leafPath(Offset.zero, len, 0, len * .40);
    final slits = <ui.Path>[];
    for (var i = 1; i <= 3; i++) {
      final y = -len * .1 + i * len * .22;
      slits.add(
        Path()
          ..moveTo(-len, y)
          ..lineTo(0, y + len * .03)
          ..lineTo(-len, y + len * .08)
          ..close(),
      );
    }
    var shape = leaf;
    for (final slit in slits) {
      shape = Path.combine(PathOperation.difference, shape, slit);
    }
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(angle);
    canvas.drawPath(shape, Paint()..color = color);
    canvas.drawLine(
      Offset.zero,
      Offset(math.cos(0) * len * .95, 0),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1, u * .003)
        ..color = Colors.white.withValues(alpha: .22),
    );
    canvas.restore();
  }
  bigLeaf(Offset(w * .02, h * .02), u * .30, math.pi * .22, const Color(0xFF14532D));
  bigLeaf(Offset(w * .98, h * .98), u * .30, math.pi * 1.22, const Color(0xFF166534));
  bigLeaf(Offset(w * .98, h * .04), u * .18, math.pi * .95, const Color(0xFF15803D));
}

void _ocean(Canvas canvas, Size size, double u) {
  final w = size.width, h = size.height;
  void band(double top, Color color, double amp) {
    final path = Path()..moveTo(0, top);
    const steps = 8;
    for (var i = 0; i <= steps; i++) {
      final x = w * i / steps;
      final y = top + math.sin(i * 1.2) * amp;
      path.lineTo(x, y);
    }
    path
      ..lineTo(w, top + u * .07)
      ..lineTo(0, top + u * .07)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }
  band(0, const Color(0xFF0EA5E9), u * .018);
  band(h - u * .055, const Color(0xFF0284C7), u * .018);
  canvas.drawRect(Rect.fromLTWH(0, 0, w, u * .006), Paint()..color = const Color(0xFFE0F2FE));
  canvas.drawRect(Rect.fromLTWH(0, h - u * .006, w, u * .006), Paint()..color = const Color(0xFFE0F2FE));
}

void _sunset(Canvas canvas, Size size, Rect photo) {
  final path = Path()
    ..fillType = PathFillType.evenOdd
    ..addRect(Offset.zero & size)
    ..addRect(photo);
  canvas.drawPath(
    path,
    Paint()
      ..shader = ui.Gradient.linear(
        Offset.zero,
        Offset(size.width, size.height),
        [const Color(0xFFFF9A5B), const Color(0xFFF0508A), const Color(0xFF6D28D9)],
      ),
  );
  canvas.drawPath(
    path,
    Paint()
      ..color = Colors.white.withValues(alpha: .10)
      ..maskFilter = const MaskFilter.blur(BlurStyle.inner, 22),
  );
  _hairline(canvas, photo, math.max(1, size.width * .0022), const Color(0x33FFFFFF));
}

void _rainbow(Canvas canvas, Rect photo, double u) {
  final rr = RRect.fromRectAndRadius(photo.deflate(u * .014), Radius.circular(u * .04));
  canvas.drawRRect(
    rr,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = u * .020
      ..shader = ui.Gradient.sweep(
        rr.center,
        const [
          Color(0xFFEF4444),
          Color(0xFFF59E0B),
          Color(0xFF22C55E),
          Color(0xFF3B82F6),
          Color(0xFF8B5CF6),
          Color(0xFFEF4444),
        ],
      ),
  );
  canvas.drawRRect(
    rr.deflate(u * .012),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = u * .004
      ..color = Colors.white.withValues(alpha: .45),
  );
}

void _sparkles(Canvas canvas, Size size, double u) {
  final rng = math.Random(77);
  final band = u * .10;
  for (var i = 0; i < 22; i++) {
    final t = rng.nextDouble() * 4;
    double x, y;
    if (t < 1) {
      x = rng.nextDouble() * size.width;
      y = rng.nextDouble() * band;
    } else if (t < 2) {
      x = rng.nextDouble() * size.width;
      y = size.height - rng.nextDouble() * band;
    } else if (t < 3) {
      x = rng.nextDouble() * band;
      y = rng.nextDouble() * size.height;
    } else {
      x = size.width - rng.nextDouble() * band;
      y = rng.nextDouble() * size.height;
    }
    final r = u * (.012 + rng.nextDouble() * .026);
    final color = rng.nextBool() ? const Color(0xFFFFFFFF) : const Color(0xFFFDE68A);
    canvas.drawPath(
      _starPath(Offset(x, y), r, points: 4, inner: .18, rotation: rng.nextDouble()),
      Paint()..color = color,
    );
  }
  for (var i = 0; i < 18; i++) {
    final x = rng.nextDouble() * size.width;
    final y = rng.nextDouble() * size.height;
    canvas.drawCircle(Offset(x, y), u * .0035, Paint()..color = Colors.white.withValues(alpha: .7));
  }
}

void _goldStars(Canvas canvas, Size size, double u) {
  final w = size.width, h = size.height;
  final gold = Paint()..color = const Color(0xFFE0B347);
  final spots = <(double, double, double)>[
    (.055, .06, .040),
    (.135, .115, .022),
    (.05, .16, .018),
    (.945, .94, .040),
    (.865, .885, .022),
    (.95, .84, .018),
    (.5, .025, .020),
  ];
  for (final s in spots) {
    canvas.drawPath(
      _starPath(Offset(w * s.$1, h * s.$2), u * s.$3, points: 5, inner: .44, rotation: -.4),
      gold,
    );
  }
}

void _christmas(Canvas canvas, Size size, double u) {
  final w = size.width, h = size.height;
  final garland = Paint()..color = const Color(0xFF15803D);
  for (var i = 0; i <= 26; i++) {
    final t = i / 26;
    final x = t * w;
    final y = h * .022 + math.sin(t * math.pi * 4) * u * .010;
    canvas.drawCircle(Offset(x, y), u * .016, garland);
    canvas.drawCircle(Offset(x, y + u * .008), u * .013, Paint()..color = const Color(0xFF166534));
  }
  final baubles = <(double, double, double, Color)>[
    (.12, .022, .020, const Color(0xFFDC2626)),
    (.44, .030, .016, const Color(0xFFFBBF24)),
    (.72, .020, .022, const Color(0xFFDC2626)),
    (.94, .030, .015, const Color(0xFFFDE68A)),
  ];
  for (final b in baubles) {
    final c = Offset(w * b.$1, h * b.$2 + u * .028);
    canvas.drawLine(Offset(c.dx, h * b.$2), c - Offset(0, u * b.$3), Paint()..color = const Color(0xFFE5E7EB));
    canvas.drawCircle(c, u * b.$3, Paint()..color = b.$4);
    canvas.drawCircle(c - Offset(u * b.$3 * .3, u * b.$3 * .3), u * b.$3 * .28, Paint()..color = Colors.white.withValues(alpha: .45));
  }
  _leafCluster(canvas, Offset(w, 0), u * .26, math.pi * .75, u);
}

void _snow(Canvas canvas, Size size, double u) {
  final rng = math.Random(9);
  final band = u * .085;
  for (var i = 0; i < 16; i++) {
    final t = rng.nextDouble() * 4;
    double x, y;
    if (t < 1) {
      x = rng.nextDouble() * size.width;
      y = rng.nextDouble() * band;
    } else if (t < 2) {
      x = rng.nextDouble() * size.width;
      y = size.height - rng.nextDouble() * band;
    } else if (t < 3) {
      x = rng.nextDouble() * band;
      y = rng.nextDouble() * size.height;
    } else {
      x = size.width - rng.nextDouble() * band;
      y = rng.nextDouble() * size.height;
    }
    _snowflake(canvas, Offset(x, y), u * (.016 + rng.nextDouble() * .022), const Color(0xFFEAF6FF));
  }
  for (var i = 0; i < 40; i++) {
    final x = rng.nextDouble() * size.width;
    final y = rng.nextDouble() * size.height;
    canvas.drawCircle(Offset(x, y), u * .004, Paint()..color = Colors.white.withValues(alpha: .8));
  }
}

void _gold(Canvas canvas, Size size, Rect photo, double u) {
  final outer = Offset.zero & size;
  final path = Path()
    ..fillType = PathFillType.evenOdd
    ..addRect(outer)
    ..addRect(photo);
  canvas.drawPath(
    path,
    Paint()
      ..shader = ui.Gradient.linear(
        outer.topLeft,
        outer.bottomRight,
        const [Color(0xFFF6E27A), Color(0xFFC9A227), Color(0xFFF7EFB0), Color(0xFFB8860B)],
      ),
  );
  _hairline(canvas, photo.deflate(u * .004), math.max(1, u * .004), const Color(0xFF8C6D1F));
  _hairline(canvas, photo.deflate(u * .014), math.max(1, u * .0022), const Color(0x66FFF3C4));
  for (final c in [photo.topLeft, photo.topRight, photo.bottomLeft, photo.bottomRight]) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(math.pi / 4);
    canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: u * .026, height: u * .026), Paint()..color = const Color(0xFFFFF4C2));
    canvas.restore();
  }
}

void _lights(Canvas canvas, Size size, double u) {
  final w = size.width, h = size.height;
  final rope = Path()
    ..moveTo(-u * .02, h * .022)
    ..quadraticBezierTo(w * .5, h * .075, w + u * .02, h * .024);
  canvas.drawPath(
    rope,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1, u * .0035)
      ..color = const Color(0xFF2A2A31),
  );
  const bulbs = [Color(0xFFF87171), Color(0xFFFBBF24), Color(0xFF34D399), Color(0xFF60A5FA), Color(0xFFF472B6)];
  for (var i = 0; i < 8; i++) {
    final t = (i + .5) / 8;
    final x = t * w;
    final y = (1 - t) * (1 - t) * h * .022 + 2 * (1 - t) * t * h * .058 + t * t * h * .024 + u * .026;
    final color = bulbs[i % bulbs.length];
    canvas.drawCircle(Offset(x, y), u * .020, Paint()..color = color.withValues(alpha: .35)..maskFilter = MaskFilter.blur(BlurStyle.normal, u * .022));
    canvas.drawCircle(Offset(x, y), u * .014, Paint()..color = color);
    canvas.drawCircle(Offset(x - u * .004, y - u * .005), u * .005, Paint()..color = Colors.white.withValues(alpha: .8));
  }
}

// ------------------------------------------------------------- photo usage

Color _paperOf(SnoopFrame frame) {
  switch (frame) {
    case SnoopFrame.film:
      return const Color(0xFF16161A);
    case SnoopFrame.gold:
      return const Color(0xFFF7EFB0);
    case SnoopFrame.polaroid:
    case SnoopFrame.classic:
    case SnoopFrame.doubleLine:
    case SnoopFrame.postcard:
    case SnoopFrame.lace:
    case SnoopFrame.torn:
      return const Color(0xFFFDFDFB);
    default:
      return const Color(0xFFFFFFFF);
  }
}

/// Where the photo sits inside a framed canvas of [size].
Rect snoopFramePhotoRect(Size size, SnoopFrame frame) {
  final u = math.min(size.width, size.height);
  final inset = snoopFrameInset(frame);
  final side = inset.side * u;
  final bottom = (inset.bottom ?? inset.side) * u;
  return Rect.fromLTRB(side, side, size.width - side, size.height - side - bottom);
}

/// Canvas size that wraps a [photoWidth] x [photoHeight] photo in [frame],
/// scaled so its longest side is [longSide].
Size snoopFramedCanvasSize(double photoWidth, double photoHeight, SnoopFrame frame, double longSide) {
  final inset = snoopFrameInset(frame);
  final bottom = inset.bottom ?? inset.side;
  var unit = longSide * .02;
  var width = photoWidth;
  var height = photoHeight;
  // the insets are relative to the short side of the canvas, so solve for it
  for (var i = 0; i < 8; i++) {
    width = photoWidth + 2 * inset.side * unit;
    height = photoHeight + (2 * inset.side + bottom) * unit;
    unit = math.min(width, height);
  }
  final scale = longSide / math.max(width, height);
  return Size(math.max(8, width * scale), math.max(8, height * scale));
}

/// Draws [image] inside [frame], covering the whole [size] canvas.
void paintFramedPhoto(
  Canvas canvas,
  Size size,
  SnoopFrame frame,
  ui.Image image, {
  String caption = '',
  Color captionColor = const Color(0xFF26262B),
}) {
  canvas.drawRect(Offset.zero & size, Paint()..color = _paperOf(frame));
  final photo = snoopFramePhotoRect(size, frame);
  final u = math.min(size.width, size.height);
  final iw = image.width.toDouble(), ih = image.height.toDouble();
  final scale = math.max(photo.width / iw, photo.height / ih);
  final dw = iw * scale, dh = ih * scale;
  final srcW = photo.width / scale, srcH = photo.height / scale;
  final src = Rect.fromCenter(
    center: Offset(iw / 2, ih / 2),
    width: math.min(iw, srcW),
    height: math.min(ih, srcH),
  );
  canvas.save();
  canvas.clipRect(photo);
  canvas.drawImageRect(image, src, Rect.fromCenter(center: photo.center, width: dw, height: dh), Paint()..filterQuality = FilterQuality.high);
  canvas.restore();
  paintSnoopFrame(canvas, size, frame, inner: photo);
  final text = caption.trim();
  if (text.isNotEmpty && photo.bottom < size.height - u * .01) {
    final band = size.height - photo.bottom;
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: captionColor,
          fontSize: math.max(9, math.min(band * .42, size.width * .05)),
          fontWeight: FontWeight.w600,
          height: 1.1,
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: size.width - photo.left * 2);
    painter.paint(
      canvas,
      Offset((size.width - painter.width) / 2, photo.bottom + (band - painter.height) / 2),
    );
  }
}

/// Miniature used by the frame pickers.
class SnoopFrameThumb extends StatelessWidget {
  const SnoopFrameThumb({super.key, required this.frame, this.size = 58, this.selected = false, this.radius = 12});

  final SnoopFrame frame;
  final double size;
  final bool selected;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: selected ? const Color(0xFF8B5CF6) : Colors.white24, width: selected ? 2 : 1),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius - 1),
        child: CustomPaint(painter: _SnoopFrameThumbPainter(frame)),
      ),
    );
  }
}

class _SnoopFrameThumbPainter extends CustomPainter {
  const _SnoopFrameThumbPainter(this.frame);

  final SnoopFrame frame;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(
          rect.topLeft,
          rect.bottomRight,
          const [Color(0xFF3B2C63), Color(0xFF8B5CF6), Color(0xFF22D3EE)],
          const [0, .55, 1],
        ),
    );
    canvas.drawCircle(rect.center, size.width * .16, Paint()..color = Colors.white.withValues(alpha: .22));
    paintSnoopFrame(canvas, size, frame);
  }

  @override
  bool shouldRepaint(_SnoopFrameThumbPainter oldDelegate) => oldDelegate.frame != frame;
}
