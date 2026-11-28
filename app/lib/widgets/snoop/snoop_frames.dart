import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

/// Decorative frames shared by the collage editor and the single photo frame
/// tool. Everything is painted with Skia paths, so the same code produces the
/// small thumbnail, the live preview and the 3200 px export.
enum SnoopFrame {
  none,
  // classic
  polaroid,
  polaroidBlack,
  classic,
  doubleLine,
  museum,
  deckle,
  wood,
  silver,
  artDeco,
  ornate,
  tape,
  torn,
  postcard,
  film,
  // party
  confetti,
  balloons,
  bunting,
  streamers,
  candy,
  glitter,
  // love
  heartsCorner,
  heartsRain,
  lace,
  rosePetals,
  // nature
  leaves,
  flowers,
  petals,
  tropical,
  ocean,
  sunset,
  eucalyptus,
  // neon
  neonPurple,
  neonCyan,
  neonPink,
  rainbow,
  sparkle,
  // dates
  christmas,
  snow,
  gold,
  lights,
  // modern
  minimal,
  galleryBlack,
  storyRing,
}

class SnoopFrameGroup {
  const SnoopFrameGroup(this.name, this.frames);

  final String name;
  final List<SnoopFrame> frames;
}

const snoopFrameGroups = <SnoopFrameGroup>[
  SnoopFrameGroup('Clássicas', [
    SnoopFrame.polaroid,
    SnoopFrame.polaroidBlack,
    SnoopFrame.classic,
    SnoopFrame.doubleLine,
    SnoopFrame.museum,
    SnoopFrame.deckle,
    SnoopFrame.wood,
    SnoopFrame.silver,
    SnoopFrame.artDeco,
    SnoopFrame.ornate,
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
    SnoopFrame.glitter,
  ]),
  SnoopFrameGroup('Amor', [
    SnoopFrame.heartsCorner,
    SnoopFrame.heartsRain,
    SnoopFrame.lace,
    SnoopFrame.rosePetals,
  ]),
  SnoopFrameGroup('Natureza', [
    SnoopFrame.leaves,
    SnoopFrame.flowers,
    SnoopFrame.petals,
    SnoopFrame.tropical,
    SnoopFrame.ocean,
    SnoopFrame.sunset,
    SnoopFrame.eucalyptus,
  ]),
  SnoopFrameGroup('Neon', [
    SnoopFrame.neonPurple,
    SnoopFrame.neonCyan,
    SnoopFrame.neonPink,
    SnoopFrame.rainbow,
    SnoopFrame.sparkle,
  ]),
  SnoopFrameGroup('Datas', [
    SnoopFrame.christmas,
    SnoopFrame.snow,
    SnoopFrame.gold,
    SnoopFrame.lights,
  ]),
  SnoopFrameGroup('Modernas', [
    SnoopFrame.minimal,
    SnoopFrame.galleryBlack,
    SnoopFrame.storyRing,
  ]),
];

const _names = <SnoopFrame, String>{
  SnoopFrame.none: 'Nenhuma',
  SnoopFrame.polaroid: 'Polaroid',
  SnoopFrame.polaroidBlack: 'Polaroid preta',
  SnoopFrame.classic: 'Clássica',
  SnoopFrame.doubleLine: 'Filete duplo',
  SnoopFrame.museum: 'Museu',
  SnoopFrame.deckle: 'Papel feito à mão',
  SnoopFrame.wood: 'Madeira',
  SnoopFrame.silver: 'Prata',
  SnoopFrame.artDeco: 'Art déco',
  SnoopFrame.ornate: 'Filigrana',
  SnoopFrame.tape: 'Fita washi',
  SnoopFrame.torn: 'Papel rasgado',
  SnoopFrame.postcard: 'Postal',
  SnoopFrame.film: 'Filme 35 mm',
  SnoopFrame.confetti: 'Confete',
  SnoopFrame.balloons: 'Balões',
  SnoopFrame.bunting: 'Bandeirolas',
  SnoopFrame.streamers: 'Serpentina',
  SnoopFrame.candy: 'Listras',
  SnoopFrame.glitter: 'Glitter dourado',
  SnoopFrame.heartsCorner: 'Corações',
  SnoopFrame.heartsRain: 'Chuva de amor',
  SnoopFrame.lace: 'Renda',
  SnoopFrame.rosePetals: 'Pétalas de rosa',
  SnoopFrame.leaves: 'Folhas',
  SnoopFrame.flowers: 'Flores',
  SnoopFrame.petals: 'Pétalas',
  SnoopFrame.tropical: 'Tropical',
  SnoopFrame.ocean: 'Ondas',
  SnoopFrame.sunset: 'Pôr do sol',
  SnoopFrame.eucalyptus: 'Eucalipto',
  SnoopFrame.neonPurple: 'Neon roxo',
  SnoopFrame.neonCyan: 'Neon ciano',
  SnoopFrame.neonPink: 'Neon rosa',
  SnoopFrame.rainbow: 'Arco-íris',
  SnoopFrame.sparkle: 'Brilhos',
  SnoopFrame.christmas: 'Natal',
  SnoopFrame.snow: 'Neve',
  SnoopFrame.gold: 'Ouro',
  SnoopFrame.lights: 'Luzes',
  SnoopFrame.minimal: 'Minimalista',
  SnoopFrame.galleryBlack: 'Galeria preta',
  SnoopFrame.storyRing: 'Anel de story',
};

const _hints = <SnoopFrame, String>{
  SnoopFrame.none: 'Sem moldura.',
  SnoopFrame.polaroid: 'Papel branco com faixa larga embaixo, sombra suave e textura.',
  SnoopFrame.polaroidBlack: 'Polaroid de papel preto, para fotos claras.',
  SnoopFrame.classic: 'Passe-partout marfim com chanfro em relevo.',
  SnoopFrame.doubleLine: 'Filete duplo dourado sobre papel marfim.',
  SnoopFrame.museum: 'Passe-partout fundo, fio dourado e sombra de quadro.',
  SnoopFrame.deckle: 'Papel artesanal com borda irregular e fibras.',
  SnoopFrame.wood: 'Moldura de madeira escura com veios e filete dourado.',
  SnoopFrame.silver: 'Metal escovado com chanfro e brilho lateral.',
  SnoopFrame.artDeco: 'Cantos escalonados em ouro sobre fundo escuro.',
  SnoopFrame.ornate: 'Cantos de filigrana barroca dourada.',
  SnoopFrame.tape: 'Fita washi segurando a foto nos cantos.',
  SnoopFrame.torn: 'Borda de papel rasgado, estilo diário.',
  SnoopFrame.postcard: 'Postal com selo, carimbo e linha pontilhada.',
  SnoopFrame.film: 'Fotograma de 35 mm com perfurações e marcações.',
  SnoopFrame.confetti: 'Confete colorido caindo pelas bordas.',
  SnoopFrame.balloons: 'Balões de festa com brilho e fio.',
  SnoopFrame.bunting: 'Bandeirolas penduradas no topo.',
  SnoopFrame.streamers: 'Serpentinas enroladas nos cantos.',
  SnoopFrame.candy: 'Listras diagonais nas laterais.',
  SnoopFrame.glitter: 'Poeira dourada brilhando na borda.',
  SnoopFrame.heartsCorner: 'Corações em relevo nos cantos.',
  SnoopFrame.heartsRain: 'Corações pequenos espalhados.',
  SnoopFrame.lace: 'Borda de renda com ondas e furinhos.',
  SnoopFrame.rosePetals: 'Pétalas de rosa com veios e sombra.',
  SnoopFrame.leaves: 'Folhas verdes em relevo nos cantos.',
  SnoopFrame.flowers: 'Flores delicadas nas bordas.',
  SnoopFrame.petals: 'Pétalas caindo.',
  SnoopFrame.tropical: 'Folhas tropicais grandes nos cantos.',
  SnoopFrame.ocean: 'Ondas do mar com espuma.',
  SnoopFrame.sunset: 'Degradê quente com sol e pássaros.',
  SnoopFrame.eucalyptus: 'Ramo de eucalipto prateado.',
  SnoopFrame.neonPurple: 'Tubo neon roxo com halo.',
  SnoopFrame.neonCyan: 'Tubo neon ciano com halo.',
  SnoopFrame.neonPink: 'Tubo neon rosa com halo.',
  SnoopFrame.rainbow: 'Anel em degradê de arco-íris.',
  SnoopFrame.sparkle: 'Brilhos e estrelinhas de quatro pontas.',
  SnoopFrame.christmas: 'Guirlanda de pinheiro, bolas e luzes.',
  SnoopFrame.snow: 'Flocos de neve e geada nos cantos.',
  SnoopFrame.gold: 'Moldura dourada em relevo, bem elegante.',
  SnoopFrame.lights: 'Pisca-pisca aceso no topo.',
  SnoopFrame.minimal: 'Papel branco com um fio preto fino.',
  SnoopFrame.galleryBlack: 'Passe-partout preto com fio claro.',
  SnoopFrame.storyRing: 'Anel colorido de story em volta da foto.',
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

class _Geo {
  const _Geo(this.paper, this.side, [this.bottom]);

  final Color paper;
  final double side;
  final double? bottom;
}

const _paperCream = Color(0xFFF6F1E6);
const _paperWhite = Color(0xFFFDFCF8);
const _paperIvory = Color(0xFFF1EAD9);
const _goldA = Color(0xFFF5D77A);
const _goldB = Color(0xFFC9973B);
const _goldC = Color(0xFF8C5E1A);

const _geo = <SnoopFrame, _Geo>{
  SnoopFrame.polaroid: _Geo(_paperWhite, .055, .175),
  SnoopFrame.polaroidBlack: _Geo(Color(0xFF17161A), .055, .175),
  SnoopFrame.classic: _Geo(_paperCream, .042),
  SnoopFrame.doubleLine: _Geo(_paperIvory, .050),
  SnoopFrame.museum: _Geo(const Color(0xFFF4EFE3), .078),
  SnoopFrame.deckle: _Geo(_paperCream, .052),
  SnoopFrame.wood: _Geo(const Color(0xFF3B2519), .072),
  SnoopFrame.silver: _Geo(const Color(0xFFDCDEE3), .066),
  SnoopFrame.artDeco: _Geo(const Color(0xFF14121A), .062),
  SnoopFrame.ornate: _Geo(_paperIvory, .078),
  SnoopFrame.tape: _Geo(_paperWhite, .048),
  SnoopFrame.torn: _Geo(_paperCream, .050),
  SnoopFrame.postcard: _Geo(const Color(0xFFF7EFDF), .052, .048),
  SnoopFrame.film: _Geo(Color(0xFF141318), .048),
  SnoopFrame.minimal: _Geo(_paperWhite, .040),
  SnoopFrame.galleryBlack: _Geo(const Color(0xFF0E0D11), .085),
};

SnoopFrameInset snoopFrameInset(SnoopFrame frame) {
  final geo = _geo[frame];
  if (geo == null) return const SnoopFrameInset(0);
  return SnoopFrameInset(geo.side, geo.bottom);
}

Color _paperOf(SnoopFrame frame) => _geo[frame]?.paper ?? const Color(0xFFFFFFFF);

Rect _padded(Rect rect, double inset) => Rect.fromLTRB(rect.left + inset, rect.top + inset, rect.right - inset, rect.bottom - inset);

Rect _photoRectOf(Size size, SnoopFrame frame) {
  final u = math.min(size.width, size.height);
  final inset = snoopFrameInset(frame);
  final side = inset.side * u;
  final bottom = (inset.bottom ?? inset.side) * u;
  return Rect.fromLTRB(side, side, size.width - side, size.height - side - bottom);
}

/// Where the photo sits inside a framed canvas of [size].
Rect snoopFramePhotoRect(Size size, SnoopFrame frame) => _photoRectOf(size, frame);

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

Path _petalPath(Offset c, double len, double width, double angle) {
  final p = Path();
  final dx = math.cos(angle), dy = math.sin(angle);
  final nx = -dy, ny = dx;
  p.moveTo(c.dx, c.dy);
  p.cubicTo(
    c.dx + nx * width + dx * len * .45,
    c.dy + ny * width + dy * len * .45,
    c.dx + nx * width * .55 + dx * len,
    c.dy + ny * width * .55 + dy * len,
    c.dx + dx * len * 1.05,
    c.dy + dy * len * 1.05,
  );
  p.cubicTo(
    c.dx - nx * width * .55 + dx * len,
    c.dy - ny * width * .55 + dy * len,
    c.dx - nx * width + dx * len * .45,
    c.dy - ny * width + dy * len * .45,
    c.dx,
    c.dy,
  );
  p.close();
  return p;
}


void _flower(Canvas canvas, Offset c, double r, Color petal, Color core, {int petals = 6, double rotation = 0, Color? edge}) {
  for (var i = 0; i < petals; i++) {
    final a = rotation + i * 2 * math.pi / petals;
    final p = _petalPath(c, r * .62, r * .34, a);
    canvas.drawPath(
      p,
      Paint()
        ..shader = ui.Gradient.linear(c, Offset(c.dx + math.cos(a) * r, c.dy + math.sin(a) * r), [
          Color.lerp(petal, Colors.white, .35)!,
          edge ?? Color.lerp(petal, Colors.black, .12)!,
        ]),
    );
  }
  canvas.drawCircle(c, r * .30, Paint()..color = core);
  canvas.drawCircle(c, r * .30, Paint()..style = PaintingStyle.stroke..strokeWidth = math.max(.6, r * .03)..color = Color.lerp(core, Colors.black, .25)!);
  final rng = math.Random(petals + r.round());
  for (var i = 0; i < 7; i++) {
    final a = rng.nextDouble() * math.pi * 2;
    final d = r * .16 * rng.nextDouble();
    canvas.drawCircle(Offset(c.dx + math.cos(a) * d, c.dy + math.sin(a) * d), math.max(.6, r * .022), Paint()..color = Color.lerp(core, Colors.white, .5)!);
  }
}

void _leaf(Canvas canvas, Offset c, double len, double angle, double width, Color base) {
  final p = _petalPath(c, len, width, angle);
  final tip = Offset(c.dx + math.cos(angle) * len, c.dy + math.sin(angle) * len);
  canvas.drawPath(
    p,
    Paint()..shader = ui.Gradient.linear(c, tip, [Color.lerp(base, Colors.black, .18)!, Color.lerp(base, Colors.white, .18)!]),
  );
  canvas.drawPath(
    p,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(.5, len * .018)
      ..color = Color.lerp(base, Colors.black, .45)!.withValues(alpha: .5),
  );
  canvas.drawLine(
    c,
    tip,
    Paint()
      ..strokeWidth = math.max(.5, len * .016)
      ..color = Color.lerp(base, Colors.white, .45)!.withValues(alpha: .75),
  );
}

void _dropShadow(Canvas canvas, Rect rect, double blur, {double dy = 0, Color color = const Color(0x40000000)}) {
  canvas.drawRect(
    rect.shift(Offset(0, dy)),
    Paint()
      ..color = color
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, blur),
  );
}

void _grain(Canvas canvas, Rect rect, double u, {Color color = const Color(0x12000000)}) {
  if (rect.width <= 0 || rect.height <= 0) return;
  final rng = math.Random(31);
  final area = rect.width * rect.height / (u * u);
  final count = area.isFinite ? (area * 260).clamp(40, 700).round() : 120;
  final paint = Paint()..color = color;
  for (var i = 0; i < count; i++) {
    final p = Offset(rect.left + rng.nextDouble() * rect.width, rect.top + rng.nextDouble() * rect.height);
    canvas.drawCircle(p, u * .0012 + rng.nextDouble() * u * .0018, paint);
  }
}

void _bevel(Canvas canvas, Rect rect, double w, {Color light = const Color(0x66FFFFFF), Color dark = const Color(0x33000000)}) {
  final l = Paint()..color = light..strokeWidth = w;
  final d = Paint()..color = dark..strokeWidth = w;
  canvas.drawLine(rect.topLeft + Offset(w * .5, w * .5), rect.topRight + Offset(-w * .5, w * .5), l);
  canvas.drawLine(rect.topLeft + Offset(w * .5, w * .5), rect.bottomLeft + Offset(w * .5, -w * .5), l);
  canvas.drawLine(rect.bottomLeft + Offset(w * .5, -w * .5), rect.bottomRight + Offset(-w * .5, -w * .5), d);
  canvas.drawLine(rect.topRight + Offset(-w * .5, w * .5), rect.bottomRight + Offset(-w * .5, -w * .5), d);
}

void _stroke(Canvas canvas, Rect rect, double w, Color color, {double radius = 0}) {
  canvas.drawRRect(
    RRect.fromRectAndRadius(rect, Radius.circular(radius)),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..color = color,
  );
}

void _goldLine(Canvas canvas, Rect rect, double w) {
  final paint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..shader = ui.Gradient.linear(rect.topLeft, rect.bottomRight, const [_goldC, _goldA, _goldB, _goldA, _goldC]);
  canvas.drawRect(rect, paint);
}



void _filigree(Canvas canvas, Offset corner, double s, Color color, {bool fx = false, bool fy = false}) {
  canvas.save();
  canvas.translate(corner.dx, corner.dy);
  canvas.scale(fx ? -1 : 1, fy ? -1 : 1);
  final main = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = math.max(.8, s * .045)
    ..strokeCap = StrokeCap.round;
  final soft = Paint()
    ..color = Color.lerp(color, Colors.white, .35)!
    ..style = PaintingStyle.stroke
    ..strokeWidth = math.max(.6, s * .022)
    ..strokeCap = StrokeCap.round;
  final curve = Path()
    ..moveTo(s * .04, s * .96)
    ..cubicTo(s * .04, s * .40, s * .34, s * .06, s * .96, s * .05);
  canvas.drawPath(curve, main);
  final second = Path()
    ..moveTo(s * .20, s * .80)
    ..cubicTo(s * .20, s * .46, s * .46, s * .20, s * .80, s * .20);
  canvas.drawPath(second, soft);
  final curl = Path()
    ..moveTo(s * .30, s * .60)
    ..cubicTo(s * .30, s * .42, s * .44, s * .32, s * .60, s * .38);
  canvas.drawPath(curl, soft);
  canvas.drawCircle(Offset(s * .30, s * .30), s * .05, Paint()..color = color);
  canvas.drawCircle(Offset(s * .30, s * .30), s * .025, Paint()..color = Color.lerp(color, Colors.white, .55)!);
  final dot = Paint()..color = color;
  canvas.drawCircle(Offset(s * .62, s * .10), s * .028, dot);
  canvas.drawCircle(Offset(s * .10, s * .62), s * .028, dot);
  canvas.restore();
}

// ------------------------------------------------------------- dispatcher

/// Paints [frame] on top of the artwork already drawn in [size].
///
/// [inner] is the rectangle occupied by the photo in the single photo tool.
/// Without it (collage) mat frames draw their paper band over the canvas edges,
/// so the same art reads as a frame in both places.
void paintSnoopFrame(Canvas canvas, Size size, SnoopFrame frame, {Rect? inner}) {
  if (frame == SnoopFrame.none) return;
  final u = math.min(size.width, size.height);
  final photo = inner ?? _photoRectOf(size, frame);
  canvas.save();
  canvas.clipRect(Offset.zero & size);
  if (inner != null && photo.width > 0 && photo.height > 0) {
    canvas.save();
    final outside = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size)
      ..addRect(photo);
    canvas.clipPath(outside);
    _dropShadow(canvas, photo.inflate(u * .004), u * .022, dy: u * .008, color: const Color(0x3D000000));
    canvas.restore();
  }
  final accent = _accentOf(frame);
  switch (frame) {
    case SnoopFrame.none:
      break;
    case SnoopFrame.polaroid:
      _paper(canvas, size, photo, _paperWhite, u, grain: true);
      _polaroid(canvas, size, photo, u, dark: false);
      break;
    case SnoopFrame.polaroidBlack:
      _paper(canvas, size, photo, const Color(0xFF17161A), u, grain: true);
      _polaroid(canvas, size, photo, u, dark: true);
      break;
    case SnoopFrame.classic:
      _mat(canvas, size, photo, _paperCream);
      _grain(canvas, _padded(Offset.zero & size, u * .004), u, color: const Color(0x0F000000));
      _bevel(canvas, _padded(photo, u * .010), u * .006);
      _stroke(canvas, _padded(photo, u * .004), math.max(1, u * .0025), const Color(0x22000000));
      _stroke(canvas, _padded(Offset.zero & size, u * .003), math.max(1, u * .003), const Color(0x14000000));
      break;
    case SnoopFrame.doubleLine:
      _mat(canvas, size, photo, _paperIvory);
      _grain(canvas, Offset.zero & size, u, color: const Color(0x12000000));
      _goldLine(canvas, _padded(photo, u * .009), math.max(1, u * .0045));
      _goldLine(canvas, _padded(photo, u * .024), math.max(1, u * .0016));
      _bevel(canvas, _padded(photo, u * .018), u * .005, light: const Color(0x33FFFFFF), dark: const Color(0x22000000));
      break;
    case SnoopFrame.museum:
      _mat(canvas, size, photo, const Color(0xFFF4EFE3));
      _grain(canvas, Offset.zero & size, u, color: const Color(0x10000000));
      _stroke(canvas, _padded(Offset.zero & size, u * .006), math.max(1, u * .004), const Color(0x1A000000));
      _bevel(canvas, _padded(Offset.zero & size, u * .012), u * .010, light: const Color(0x66FFFFFF), dark: const Color(0x2E000000));
      _goldLine(canvas, _padded(photo, u * .012), math.max(1, u * .003));
      _stroke(canvas, _padded(photo, u * .006), math.max(1, u * .002), const Color(0x1F000000));
      break;
    case SnoopFrame.deckle:
      _deckle(canvas, size, photo, u);
      break;
    case SnoopFrame.wood:
      _wood(canvas, size, photo, u);
      break;
    case SnoopFrame.silver:
      _silver(canvas, size, photo, u);
      break;
    case SnoopFrame.artDeco:
      _artDeco(canvas, size, photo, u);
      break;
    case SnoopFrame.ornate:
      _ornate(canvas, size, photo, u);
      break;
    case SnoopFrame.tape:
      _tape(canvas, size, photo, u);
      break;
    case SnoopFrame.torn:
      _torn(canvas, size, photo, u);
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
    case SnoopFrame.glitter:
      _glitter(canvas, size, photo, u);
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
    case SnoopFrame.rosePetals:
      _rosePetals(canvas, size, u);
      break;
    case SnoopFrame.leaves:
      _leaves(canvas, size, u);
      break;
    case SnoopFrame.flowers:
      _flowers(canvas, size, u);
      break;
    case SnoopFrame.petals:
      _petals(canvas, size, u);
      break;
    case SnoopFrame.tropical:
      _tropical(canvas, size, u);
      break;
    case SnoopFrame.ocean:
      _ocean(canvas, size, u);
      break;
    case SnoopFrame.sunset:
      _sunset(canvas, size, u);
      break;
    case SnoopFrame.eucalyptus:
      _eucalyptus(canvas, size, u);
      break;
    case SnoopFrame.neonPurple:
      _neon(canvas, size, photo, u, const Color(0xFFA855F7));
      break;
    case SnoopFrame.neonCyan:
      _neon(canvas, size, photo, u, const Color(0xFF22D3EE));
      break;
    case SnoopFrame.neonPink:
      _neon(canvas, size, photo, u, const Color(0xFFF472B6));
      break;
    case SnoopFrame.rainbow:
      _rainbow(canvas, size, photo, u);
      break;
    case SnoopFrame.sparkle:
      _sparkle(canvas, size, u);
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
    case SnoopFrame.minimal:
      _mat(canvas, size, photo, _paperWhite);
      _grain(canvas, Offset.zero & size, u, color: const Color(0x0D000000));
      _stroke(canvas, _padded(photo, u * .012), math.max(1, u * .0035), const Color(0xFF1B1B1F));
      break;
    case SnoopFrame.galleryBlack:
      _mat(canvas, size, photo, const Color(0xFF0E0D11));
      _grain(canvas, Offset.zero & size, u, color: const Color(0x14FFFFFF));
      _bevel(canvas, Offset.zero & size, u * .008, light: const Color(0x1FFFFFFF), dark: const Color(0x66000000));
      _stroke(canvas, _padded(photo, u * .020), math.max(1, u * .0022), const Color(0x66FFFFFF));
      break;
    case SnoopFrame.storyRing:
      _storyRing(canvas, size, photo, u);
      break;
  }
  if (accent != null) {
    // reserved for future per frame accents
  }
  canvas.restore();
}

Color? _accentOf(SnoopFrame frame) => null;

void _paper(Canvas canvas, Size size, Rect photo, Color color, double u, {bool grain = false}) {
  _mat(canvas, size, photo, color);
  if (grain) _grain(canvas, Offset.zero & size, u, color: const Color(0x0F000000));
  _stroke(canvas, _padded(Offset.zero & size, u * .004), math.max(1, u * .0022), const Color(0x14000000));
}

void _mat(Canvas canvas, Size size, Rect photo, Color color) {
  final path = Path()
    ..fillType = PathFillType.evenOdd
    ..addRect(Offset.zero & size)
    ..addRect(photo);
  canvas.drawPath(path, Paint()..color = color);
}

void _polaroid(Canvas canvas, Size size, Rect photo, double u, {required bool dark}) {
  final band = size.height - photo.bottom;
  final ink = dark ? Colors.white : const Color(0xFF17161A);
  _stroke(canvas, _padded(photo, u * .006), math.max(1, u * .0028), dark ? const Color(0x22FFFFFF) : const Color(0x1F000000));
  canvas.drawRect(
    Rect.fromLTRB(0, photo.bottom, size.width, size.height),
    Paint()
      ..shader = ui.Gradient.linear(
        Offset(0, photo.bottom),
        Offset(0, size.height),
        [const Color(0x00000000), dark ? const Color(0x4D000000) : const Color(0x14000000)],
      ),
  );
  _bevel(
    canvas,
    Offset.zero & size,
    u * .007,
    light: dark ? const Color(0x1FFFFFFF) : const Color(0x77FFFFFF),
    dark: dark ? const Color(0x66000000) : const Color(0x24000000),
  );
  final y = photo.bottom + band * .66;
  canvas.drawLine(
    Offset(size.width * .34, y),
    Offset(size.width * .66, y),
    Paint()
      ..color = ink.withValues(alpha: .13)
      ..strokeWidth = math.max(1, u * .0022)
      ..strokeCap = StrokeCap.round,
  );
}

void _deckle(Canvas canvas, Size size, Rect photo, double u) {
  _mat(canvas, size, photo, _paperCream);
  _grain(canvas, Offset.zero & size, u, color: const Color(0x16000000));
  final rng = math.Random(17);
  for (var i = 0; i < 40; i++) {
    final x = rng.nextDouble() * size.width;
    final y = rng.nextDouble() * size.height;
    canvas.drawCircle(Offset(x, y), u * (.004 + rng.nextDouble() * .012), Paint()..color = const Color(0x0F8A7B5C));
  }
  final edge = _wavyEdges(photo.deflate(u * .003), u * .016, 4);
  canvas.drawPath(
    edge,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1, u * .008)
      ..color = const Color(0x33000000)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, u * .006),
  );
  canvas.drawPath(
    edge,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1, u * .004)
      ..color = const Color(0x55FFFFFF),
  );
  _stroke(canvas, _padded(Offset.zero & size, u * .004), math.max(1, u * .002), const Color(0x16000000));
}

void _wood(Canvas canvas, Size size, Rect photo, double u) {
  final rect = Offset.zero & size;
  canvas.drawRect(
    rect,
    Paint()
      ..shader = ui.Gradient.linear(
        rect.topLeft,
        rect.bottomRight,
        const [Color(0xFF513322), Color(0xFF2B1A11), Color(0xFF6A4329), Color(0xFF241509)],
        const [0, .38, .74, 1],
      ),
  );
  final rng = math.Random(9);
  final paint = Paint()..style = PaintingStyle.stroke..strokeWidth = math.max(.7, u * .0022);
  for (var i = 0; i < 28; i++) {
    final y = size.height * (i + rng.nextDouble()) / 28;
    final path = Path()..moveTo(0, y);
    var x = 0.0;
    while (x < size.width) {
      final nx = x + size.width / 5;
      path.quadraticBezierTo(x + size.width / 10, y + (rng.nextDouble() - .5) * u * .022, nx, y + (rng.nextDouble() - .5) * u * .010);
      x = nx;
    }
    canvas.drawPath(path, paint..color = i.isEven ? const Color(0x1F000000) : const Color(0x14FFD9A8));
  }
  final joint = Paint()..color = const Color(0x40000000)..strokeWidth = math.max(.8, u * .003);
  canvas.drawLine(Offset.zero, photo.topLeft, joint);
  canvas.drawLine(Offset(size.width, 0), photo.topRight, joint);
  canvas.drawLine(Offset(0, size.height), photo.bottomLeft, joint);
  canvas.drawLine(Offset(size.width, size.height), photo.bottomRight, joint);
  _bevel(canvas, _padded(photo, u * .014), u * .010, light: const Color(0x66FFD9A8), dark: const Color(0x88000000));
  _goldLine(canvas, _padded(photo, u * .022), math.max(1, u * .006));
  _stroke(canvas, _padded(rect, u * .005), math.max(1, u * .004), const Color(0x33000000));
  _stroke(canvas, photo.deflate(u * .002), math.max(1, u * .003), const Color(0xB3000000));
}

void _silver(Canvas canvas, Size size, Rect photo, double u) {
  final rect = Offset.zero & size;
  canvas.drawRect(
    rect,
    Paint()
      ..shader = ui.Gradient.linear(
        rect.topLeft,
        rect.bottomRight,
        const [Color(0xFFF2F3F6), Color(0xFFBFC3CB), Color(0xFFE9EBF0), Color(0xFFA8ADB6), Color(0xFFDFE2E8)],
        const [0, .28, .52, .78, 1],
      ),
  );
  final brush = Paint()..strokeWidth = math.max(.5, u * .0012);
  for (var i = 0; i < 90; i++) {
    final y = size.height * i / 90;
    brush.color = i.isEven ? const Color(0x0F000000) : const Color(0x12FFFFFF);
    canvas.drawLine(Offset(0, y), Offset(size.width, y), brush);
  }
  _bevel(canvas, _padded(photo, u * .010), u * .012, light: const Color(0xCCFFFFFF), dark: const Color(0x66000000));
  _stroke(canvas, _padded(photo, u * .020), math.max(1, u * .0035), const Color(0x55000000));
  _stroke(canvas, _padded(photo, u * .026), math.max(1, u * .0022), const Color(0x99FFFFFF));
  _stroke(canvas, _padded(rect, u * .004), math.max(1, u * .0035), const Color(0x4D000000));
}

void _decoCorner(Canvas canvas, Offset corner, double s, {required double sx, required double sy}) {
  canvas.save();
  canvas.translate(corner.dx, corner.dy);
  canvas.scale(sx, sy);
  for (var i = 0; i < 3; i++) {
    final d = s * (.30 + i * .30);
    final p = Path()
      ..moveTo(0, d)
      ..lineTo(d * .52, d)
      ..lineTo(d * .52, d * .52)
      ..lineTo(d, d * .52)
      ..lineTo(d, 0);
    canvas.drawPath(
      p,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1, s * .030)
        ..color = _goldA.withValues(alpha: 1 - i * .26),
    );
  }
  for (var i = 0; i < 4; i++) {
    canvas.drawLine(
      Offset(s * .06, s * (.32 + i * .10)),
      Offset(s * (.32 + i * .10), s * .06),
      Paint()
        ..strokeWidth = math.max(1, s * .018)
        ..color = _goldB.withValues(alpha: .75),
    );
  }
  canvas.restore();
}

void _artDeco(Canvas canvas, Size size, Rect photo, double u) {
  _mat(canvas, size, photo, const Color(0xFF14121A));
  _grain(canvas, Offset.zero & size, u, color: const Color(0x18FFFFFF));
  _goldLine(canvas, _padded(photo, u * .012), math.max(1, u * .0035));
  _stroke(canvas, _padded(photo, u * .026), math.max(1, u * .0018), const Color(0x66C9973B));
  _decoCorner(canvas, photo.topLeft, u * .115, sx: 1, sy: 1);
  _decoCorner(canvas, photo.topRight, u * .115, sx: -1, sy: 1);
  _decoCorner(canvas, photo.bottomLeft, u * .115, sx: 1, sy: -1);
  _decoCorner(canvas, photo.bottomRight, u * .115, sx: -1, sy: -1);
  _stroke(canvas, _padded(Offset.zero & size, u * .005), math.max(1, u * .0035), const Color(0x99000000));
}

void _ornate(Canvas canvas, Size size, Rect photo, double u) {
  _mat(canvas, size, photo, _paperIvory);
  _grain(canvas, Offset.zero & size, u, color: const Color(0x14000000));
  _goldLine(canvas, _padded(photo, u * .012), math.max(1, u * .005));
  _goldLine(canvas, _padded(photo, u * .030), math.max(1, u * .0022));
  final s = u * .19;
  _filigree(canvas, photo.topLeft, s, _goldB);
  _filigree(canvas, photo.topRight, s, _goldB, fx: true);
  _filigree(canvas, photo.bottomLeft, s, _goldB, fy: true);
  _filigree(canvas, photo.bottomRight, s, _goldB, fx: true, fy: true);
  _bevel(canvas, _padded(Offset.zero & size, u * .008), u * .008, light: const Color(0x55FFFFFF), dark: const Color(0x33000000));
  _stroke(canvas, _padded(photo, u * .004), math.max(1, u * .0025), const Color(0x33000000));
}

void _tapeStrip(Canvas canvas, Offset centre, double angle, double width, {Color color = const Color(0xC8F4EFE2)}) {
  final rect = Rect.fromCenter(center: Offset.zero, width: width, height: width * .28);
  canvas.save();
  canvas.translate(centre.dx, centre.dy);
  canvas.rotate(angle);
  canvas.drawRect(rect.shift(Offset(0, width * .02)), Paint()..color = const Color(0x2E000000)..maskFilter = MaskFilter.blur(BlurStyle.normal, width * .03));
  canvas.drawRect(rect, Paint()..color = color);
  final rng = math.Random(5);
  final fiber = Paint()..strokeWidth = math.max(.5, width * .004);
  for (var i = 0; i < 14; i++) {
    final y = rect.top + rng.nextDouble() * rect.height;
    fiber.color = i.isEven ? const Color(0x22FFFFFF) : const Color(0x11000000);
    canvas.drawLine(Offset(rect.left, y), Offset(rect.right, y), fiber);
  }
  canvas.drawRect(Rect.fromLTRB(rect.left, rect.top, rect.left + width * .02, rect.bottom), Paint()..color = const Color(0x1A000000));
  canvas.restore();
}

void _tape(Canvas canvas, Size size, Rect photo, double u) {
  _mat(canvas, size, photo, _paperWhite);
  _grain(canvas, Offset.zero & size, u, color: const Color(0x0F000000));
  _tapeStrip(canvas, Offset(size.width * .13, photo.top), -.52, math.min(size.width, size.height) * .46);
  _tapeStrip(canvas, Offset(size.width * .87, photo.top), .50, math.min(size.width, size.height) * .46);
  _tapeStrip(canvas, Offset(size.width * .55, photo.bottom), .06, math.min(size.width, size.height) * .40, color: const Color(0xB8F7D9C4));
  _stroke(canvas, _padded(Offset.zero & size, u * .004), math.max(1, u * .0022), const Color(0x14000000));
}

void _torn(Canvas canvas, Size size, Rect photo, double u) {
  _mat(canvas, size, photo, _paperCream);
  _grain(canvas, Offset.zero & size, u, color: const Color(0x14000000));
  final jag = _wavyEdges(photo.deflate(u * .002), u * .020, 8);
  canvas.drawPath(
    jag.shift(Offset(0, u * .004)),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1, u * .012)
      ..color = const Color(0x33000000)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, u * .008),
  );
  canvas.drawPath(
    jag,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1, u * .006)
      ..color = const Color(0x66FFFFFF),
  );
  final rng = math.Random(12);
  final fiber = Paint()..strokeWidth = math.max(.6, u * .0025)..color = const Color(0x44FFFFFF);
  for (var i = 0; i < 26; i++) {
    final p = Offset(rng.nextDouble() * size.width, rng.nextDouble() * size.height);
    if (p.dx > photo.left - u * .02 && p.dx < photo.right + u * .02 && p.dy > photo.top - u * .02 && p.dy < photo.bottom + u * .02) continue;
    canvas.drawLine(p, p + Offset((rng.nextDouble() - .5) * u * .02, (rng.nextDouble() - .5) * u * .02), fiber);
  }
}

void _postcard(Canvas canvas, Size size, Rect photo, double u) {
  _mat(canvas, size, photo, const Color(0xFFF7EFDF));
  _grain(canvas, Offset.zero & size, u, color: const Color(0x16000000));
  _stroke(canvas, _padded(Offset.zero & size, u * .006), math.max(1, u * .0028), const Color(0x2E000000));
  _stroke(canvas, _padded(photo, u * .008), math.max(1, u * .0022), const Color(0x33000000));
  final band = size.height - photo.bottom;
  if (band > u * .02) {
    final ink = const Color(0xFF6B5B4A);
    final dash = Paint()
      ..color = ink.withValues(alpha: .45)
      ..strokeWidth = math.max(1, u * .0022)
      ..strokeCap = StrokeCap.round;
    var x = size.width * .10;
    final y = size.height - u * .010;
    while (x < size.width * .90) {
      canvas.drawLine(Offset(x, y), Offset(x + u * .012, y), dash);
      x += u * .024;
    }
  }
  final stamp = Rect.fromLTWH(size.width - u * .185, u * .020, u * .13, u * .16);
  canvas.drawRect(stamp.shift(Offset(u * .003, u * .004)), Paint()..color = const Color(0x33000000)..maskFilter = MaskFilter.blur(BlurStyle.normal, u * .006));
  canvas.drawRect(stamp, Paint()..color = const Color(0xFFE8DCC4));
  final stampArt = stamp.deflate(u * .018);
  canvas.drawRect(
    stampArt,
    Paint()
      ..shader = ui.Gradient.linear(stampArt.topLeft, stampArt.bottomRight, const [Color(0xFF9AB7C4), Color(0xFFC9A46A), Color(0xFF7E9E8B)]),
  );
  canvas.drawCircle(stampArt.center, stampArt.shortestSide * .30, Paint()..color = Color(0xCCFFFFFF));
  canvas.drawCircle(stampArt.center, stampArt.shortestSide * .30, Paint()..style = PaintingStyle.stroke..strokeWidth = math.max(1, u * .002)..color = const Color(0x66000000));
  final tooth = Paint()..color = const Color(0xFFF7EFDF);
  for (var i = 0; i < 16; i++) {
    final t = i / 16;
    canvas.drawCircle(Offset(stamp.left + stamp.width * t, stamp.top), stamp.width * .045, tooth);
    canvas.drawCircle(Offset(stamp.left + stamp.width * t, stamp.bottom), stamp.width * .045, tooth);
    canvas.drawCircle(Offset(stamp.left, stamp.top + stamp.height * t), stamp.width * .045, tooth);
    canvas.drawCircle(Offset(stamp.right, stamp.top + stamp.height * t), stamp.width * .045, tooth);
  }
  final mark = Offset(size.width - u * .30, u * .13);
  canvas.drawCircle(mark, u * .062, Paint()..style = PaintingStyle.stroke..strokeWidth = math.max(1, u * .0035)..color = const Color(0x556B5B4A));
  canvas.drawCircle(mark, u * .044, Paint()..style = PaintingStyle.stroke..strokeWidth = math.max(1, u * .0022)..color = const Color(0x446B5B4A));
  final wave = Path()..moveTo(mark.dx - u * .16, mark.dy - u * .012);
  for (var i = 0; i < 4; i++) {
    wave.cubicTo(
      mark.dx - u * .10 + i * u * .03,
      mark.dy - u * .05,
      mark.dx - u * .10 + i * u * .03,
      mark.dy + u * .03,
      mark.dx - u * .04 + i * u * .03,
      mark.dy - u * .012,
    );
  }
  canvas.drawPath(wave, Paint()..style = PaintingStyle.stroke..strokeWidth = math.max(1, u * .003)..color = const Color(0x446B5B4A));
  final rng2 = math.Random(6);
  for (var i = 0; i < 18; i++) {
    canvas.drawCircle(
      Offset(rng2.nextDouble() * size.width, rng2.nextDouble() * size.height),
      u * (.002 + rng2.nextDouble() * .004),
      Paint()..color = const Color(0x0E6B5B4A),
    );
  }
}

void _film(Canvas canvas, Size size, Rect photo, double u) {
  final rect = Offset.zero & size;
  canvas.drawRect(rect, Paint()..shader = ui.Gradient.linear(rect.topLeft, rect.bottomRight, const [Color(0xFF1B1A20), Color(0xFF0C0B0F), Color(0xFF1B1A20)]));
  _grain(canvas, rect, u, color: const Color(0x14FFFFFF));
  final holeW = u * .034, holeH = u * .026;
  final gap = u * .026;
  final count = (size.width / (holeW + gap)).floor();
  final start = (size.width - count * (holeW + gap) + gap) / 2;
  final hole = Paint()..color = const Color(0xFFF3EFE4);
  final holeShade = Paint()..color = const Color(0x66000000);
  for (var i = 0; i < count; i++) {
    final x = start + i * (holeW + gap);
    for (final y in [photo.top * .30, size.height - photo.top * .30 - holeH]) {
      final r = RRect.fromRectAndRadius(Rect.fromLTWH(x, y, holeW, holeH), Radius.circular(holeH * .28));
      canvas.drawRRect(r.shift(const Offset(0, 1.2)), holeShade);
      canvas.drawRRect(r, hole);
    }
  }
  final ink = const Color(0xFFE0A03A);
  canvas.drawRect(Rect.fromLTWH(0, photo.top - u * .010, size.width, math.max(1, u * .003)), Paint()..color = ink.withValues(alpha: .55));
  canvas.drawRect(Rect.fromLTWH(0, photo.bottom + u * .007, size.width, math.max(1, u * .003)), Paint()..color = ink.withValues(alpha: .55));
  canvas.drawRect(photo, Paint()..style = PaintingStyle.stroke..strokeWidth = math.max(1, u * .004)..color = const Color(0xCC000000));
  final rng = math.Random(23);
  for (var i = 0; i < 7; i++) {
    final x = size.width * (.06 + i * .14);
    canvas.drawRect(Rect.fromLTWH(x, size.height - u * .020, u * .030, math.max(1, u * .004)), Paint()..color = ink.withValues(alpha: .35 + rng.nextDouble() * .3));
  }
}


void _confetti(Canvas canvas, Size size, Rect photo, double u) {
  const colors = <Color>[Color(0xFFF87171), Color(0xFFFBBF24), Color(0xFF34D399), Color(0xFF60A5FA), Color(0xFFA78BFA), Color(0xFFF472B6), Color(0xFFFF8A5B)];
  final rng = math.Random(41);
  final w = size.width, h = size.height;
  for (var i = 0; i < 120; i++) {
    final x = rng.nextDouble() * w;
    final y = rng.nextDouble() * h;
    final edge = math.min(math.min(x, w - x), math.min(y, h - y));
    if (edge > u * .17) continue;
    final depth = 1 - edge / (u * .17);
    final s = u * (.008 + rng.nextDouble() * .014) * (.6 + depth * .8);
    final color = colors[rng.nextInt(colors.length)];
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(rng.nextDouble() * math.pi);
    canvas.drawRect(
      Rect.fromCenter(center: Offset(0, u * .003), width: s * 1.1, height: s * 1.1),
      Paint()..color = const Color(0x38000000)..maskFilter = MaskFilter.blur(BlurStyle.normal, u * .006),
    );
    if (rng.nextBool()) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: s * 1.6, height: s * .9), Radius.circular(s * .3)),
        Paint()..color = color,
      );
    } else {
      canvas.drawCircle(Offset.zero, s * .7, Paint()..color = color);
    }
    canvas.drawCircle(Offset(-s * .2, -s * .25), s * .22, Paint()..color = Colors.white.withValues(alpha: .45));
    canvas.restore();
  }
}

void _balloon(Canvas canvas, Offset c, double r, Color color, {double tilt = 0}) {
  canvas.save();
  canvas.translate(c.dx, c.dy);
  canvas.rotate(tilt);
  final body = Path()
    ..moveTo(0, r * 1.08)
    ..cubicTo(-r * 1.12, r * .34, -r * 1.02, -r * 1.10, 0, -r * 1.10)
    ..cubicTo(r * 1.02, -r * 1.10, r * 1.12, r * .34, 0, r * 1.08)
    ..close();
  canvas.drawPath(body.shift(Offset(0, r * .10)), Paint()..color = const Color(0x33000000)..maskFilter = MaskFilter.blur(BlurStyle.normal, r * .30));
  canvas.drawPath(
    body,
    Paint()
      ..shader = ui.Gradient.radial(
        Offset(-r * .32, -r * .40),
        r * 1.9,
        [Color.lerp(color, Colors.white, .55)!, color, Color.lerp(color, Colors.black, .30)!],
        const [0, .55, 1],
      ),
  );
  canvas.drawOval(
    Rect.fromCenter(center: Offset(-r * .34, -r * .48), width: r * .42, height: r * .78),
    Paint()..color = Colors.white.withValues(alpha: .55),
  );
  final knot = Path()..moveTo(-r * .10, r * 1.05)..lineTo(0, r * 1.32)..lineTo(r * .10, r * 1.05)..close();
  canvas.drawPath(knot, Paint()..color = Color.lerp(color, Colors.black, .22)!);
  final string = Path()
    ..moveTo(0, r * 1.30)
    ..cubicTo(r * .30, r * 2.0, -r * .30, r * 2.6, r * .06, r * 3.4);
  canvas.drawPath(string, Paint()..style = PaintingStyle.stroke..strokeWidth = math.max(.8, r * .045)..color = const Color(0x66FFFFFF));
  canvas.restore();
}

void _balloons(Canvas canvas, Size size, double u) {
  _balloon(canvas, Offset(size.width * .13, size.height * .14), u * .085, const Color(0xFFF472B6), tilt: -.22);
  _balloon(canvas, Offset(size.width * .30, size.height * .07), u * .062, const Color(0xFFFBBF24), tilt: .18);
  _balloon(canvas, Offset(size.width * .88, size.height * .88), u * .080, const Color(0xFF60A5FA), tilt: .26);
  _balloon(canvas, Offset(size.width * .72, size.height * .95), u * .058, const Color(0xFFA78BFA), tilt: -.14);
}

void _bunting(Canvas canvas, Size size, double u) {
  const colors = <Color>[Color(0xFFF87171), Color(0xFFFBBF24), Color(0xFF34D399), Color(0xFF60A5FA), Color(0xFFA78BFA)];
  final y0 = size.height * .035;
  final sag = size.height * .022;
  final cord = Path()..moveTo(0, y0)..quadraticBezierTo(size.width * .5, y0 + sag, size.width, y0);
  canvas.drawPath(cord.shift(const Offset(0, 2)), Paint()..style = PaintingStyle.stroke..strokeWidth = u * .006..color = const Color(0x33000000)..maskFilter = MaskFilter.blur(BlurStyle.normal, u * .006));
  canvas.drawPath(cord, Paint()..style = PaintingStyle.stroke..strokeWidth = math.max(1, u * .0045)..color = const Color(0xFFEDE6D6));
  final rng = math.Random(29);
  const flags = 11;
  for (var i = 0; i < flags; i++) {
    final t = (i + .5) / flags;
    final x = size.width * t;
    final y = y0 + sag * 3.2 * t * (1 - t);
    final w = size.width / flags * .78;
    final h = w * 1.05;
    final color = colors[i % colors.length];
    final p = Path()..moveTo(x - w / 2, y)..lineTo(x + w / 2, y)..lineTo(x + w * .04, y + h)..close();
    canvas.drawPath(p.shift(const Offset(0, 3)), Paint()..color = const Color(0x2E000000)..maskFilter = MaskFilter.blur(BlurStyle.normal, u * .008));
    canvas.drawPath(
      p,
      Paint()..shader = ui.Gradient.linear(Offset(x - w / 2, y), Offset(x + w / 2, y + h), [Color.lerp(color, Colors.white, .28)!, Color.lerp(color, Colors.black, .16)!]),
    );
    canvas.drawLine(
      Offset(x - w / 2, y),
      Offset(x - w / 2, y + h * .28),
      Paint()..strokeWidth = math.max(.6, u * .002)..color = Colors.white.withValues(alpha: .25),
    );
    if (i.isEven) {
      canvas.drawCircle(Offset(x, y + h * .52), w * .10, Paint()..color = Colors.white.withValues(alpha: .28));
    }
    rng.nextDouble();
  }
}

void _streamers(Canvas canvas, Size size, double u) {
  void ribbon(Offset origin, double len, double radius, double turns, Color a, Color b) {
    final path = Path();
    final edge = Path();
    const steps = 120;
    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      final angle = t * turns * 2 * math.pi;
      final r = radius * (1 - t * .55);
      final point = Offset(origin.dx + math.cos(angle) * r, origin.dy + math.sin(angle) * r * .55 + len * t);
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
        edge.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    canvas.drawPath(path.shift(const Offset(0, 3)), Paint()..style = PaintingStyle.stroke..strokeWidth = u * .028..color = const Color(0x2E000000)..maskFilter = MaskFilter.blur(BlurStyle.normal, u * .010));
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = u * .026
        ..strokeCap = StrokeCap.round
        ..shader = ui.Gradient.linear(path.getBounds().topLeft, path.getBounds().bottomRight, [a, b, a]),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = u * .008
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: .38),
    );
  }

  ribbon(Offset(size.width * .10, size.height * .06), size.height * .22, u * .075, 1.6, const Color(0xFFF472B6), const Color(0xFFA855F7));
  ribbon(Offset(size.width * .92, size.height * .94), -size.height * .20, u * .070, 1.5, const Color(0xFFFBBF24), const Color(0xFFF87171));
  ribbon(Offset(size.width * .90, size.height * .08), size.height * .16, u * .050, 1.2, const Color(0xFF60A5FA), const Color(0xFF34D399));
}

void _candy(Canvas canvas, Size size, Rect photo, double u) {
  final band = Path()
    ..fillType = PathFillType.evenOdd
    ..addRect(Offset.zero & size)
    ..addRect(photo);
  canvas.save();
  canvas.clipPath(band);
  canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFFDF3F6));
  canvas.save();
  canvas.translate(size.width / 2, size.height / 2);
  canvas.rotate(-.55);
  final stripe = math.max(6.0, u * .052);
  final span = size.width + size.height;
  var x = -span;
  var i = 0;
  final colors = [const Color(0xFFF472B6), const Color(0xFFFFE1EC), const Color(0xFFFBBF24), const Color(0xFFFFF3D6)];
  while (x < span) {
    canvas.drawRect(
      Rect.fromLTWH(x, -span, stripe, span * 2),
      Paint()..color = colors[i % colors.length],
    );
    x += stripe;
    i++;
  }
  canvas.restore();
  canvas.drawRect(
    Offset.zero & size,
    Paint()
      ..shader = ui.Gradient.radial(
        Offset(size.width * .5, size.height * .5),
        size.longestSide * .62,
        [const Color(0x00000000), const Color(0x26000000)],
        const [.55, 1],
      ),
  );
  canvas.restore();
  _stroke(canvas, _padded(photo, u * .012), math.max(1, u * .004), const Color(0x66FFFFFF));
  _stroke(canvas, _padded(photo, u * .004), math.max(1, u * .0025), const Color(0x33FFFFFF));
}

void _glitter(Canvas canvas, Size size, Rect photo, double u) {
  _mat(canvas, size, photo, const Color(0xFF1C1524));
  final rng = math.Random(61);
  final w = size.width, h = size.height;
  for (var i = 0; i < 260; i++) {
    final x = rng.nextDouble() * w;
    final y = rng.nextDouble() * h;
    final edge = math.min(math.min(x, w - x), math.min(y, h - y));
    final depth = 1 - edge / (u * .22);
    if (depth <= 0) continue;
    final s = u * (.002 + rng.nextDouble() * .006) * (.5 + depth);
    final tone = const [_goldA, _goldB, Color(0xFFFFF3C4), Color(0xFFE9C46A)][rng.nextInt(4)];
    final alpha = (.25 + rng.nextDouble() * .75) * (.35 + depth * .8);
    canvas.drawCircle(Offset(x, y), s * (.9 + depth), Paint()..color = tone.withValues(alpha: alpha.clamp(0, 1))..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 1.6));
    canvas.drawCircle(Offset(x, y), s * .7, Paint()..color = tone.withValues(alpha: alpha.clamp(0, 1)));
  }
  for (var i = 0; i < 14; i++) {
    final x = rng.nextDouble() * w;
    final y = rng.nextDouble() * h;
    final edge = math.min(math.min(x, w - x), math.min(y, h - y));
    if (edge > u * .10) continue;
    final s = u * (.012 + rng.nextDouble() * .014);
    final star = _starPath(Offset(x, y), s, points: 4, inner: .22);
    canvas.drawPath(star, Paint()..color = const Color(0x66FFF3C4)..maskFilter = MaskFilter.blur(BlurStyle.normal, s * .8));
    canvas.drawPath(star, Paint()..color = _goldA);
  }
  _goldLine(canvas, _padded(photo, u * .014), math.max(1, u * .004));
}

void _heartsCorner(Canvas canvas, Size size, double u) {
  void cluster(Offset anchor, double s, double angle, {bool mirror = false}) {
    canvas.save();
    canvas.translate(anchor.dx, anchor.dy);
    canvas.rotate(angle);
    canvas.scale(mirror ? -1 : 1, 1);
    final hearts = [Offset(0, 0), Offset(s * .62, s * .40), Offset(s * .10, s * .78)];
    final sizes = [s * .52, s * .34, s * .24];
    for (var i = 0; i < hearts.length; i++) {
      final c = hearts[i];
      final r = sizes[i];
      final p = _heartPath(c, r);
      canvas.drawPath(p.shift(Offset(0, r * .10)), Paint()..color = const Color(0x40000000)..maskFilter = MaskFilter.blur(BlurStyle.normal, r * .35));
      canvas.drawPath(
        p,
        Paint()
          ..shader = ui.Gradient.linear(
            c + Offset(-r, -r),
            c + Offset(r, r),
            [Color.lerp(const Color(0xFFF43F5E), Colors.white, .45)!, const Color(0xFFBE123C)],
          ),
      );
      canvas.drawPath(p, Paint()..style = PaintingStyle.stroke..strokeWidth = math.max(.7, r * .05)..color = const Color(0x33FFFFFF));
      canvas.drawOval(
        Rect.fromCenter(center: c + Offset(-r * .38, -r * .42), width: r * .40, height: r * .26),
        Paint()..color = Colors.white.withValues(alpha: .55),
      );
    }
    canvas.restore();
  }

  cluster(Offset(size.width * .02, size.height * .02), u * .40, -.22);
  cluster(Offset(size.width * .98, size.height * .98), u * .40, math.pi - .22, mirror: true);
  cluster(Offset(size.width * .98, size.height * .02), u * .24, math.pi + .22);
}

void _heartsRain(Canvas canvas, Size size, double u) {
  final rng = math.Random(73);
  final w = size.width, h = size.height;
  for (var i = 0; i < 60; i++) {
    final x = rng.nextDouble() * w;
    final y = rng.nextDouble() * h;
    final edge = math.min(math.min(x, w - x), math.min(y, h - y));
    if (edge > u * .30) continue;
    final depth = 1 - edge / (u * .30);
    final r = u * (.010 + rng.nextDouble() * .020) * (.55 + depth);
    final tone = [const Color(0xFFF472B6), const Color(0xFFFB7185), const Color(0xFFF43F5E), const Color(0xFFE879F9)][rng.nextInt(4)];
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate((rng.nextDouble() - .5) * .9);
    final p = _heartPath(Offset.zero, r);
    canvas.drawPath(p.shift(Offset(0, r * .14)), Paint()..color = const Color(0x33000000)..maskFilter = MaskFilter.blur(BlurStyle.normal, r * .5));
    canvas.drawPath(
      p,
      Paint()..shader = ui.Gradient.linear(Offset(-r, -r), Offset(r, r), [Color.lerp(tone, Colors.white, .40)!, Color.lerp(tone, Colors.black, .18)!]),
    );
    canvas.restore();
  }
}

Path _wavyRectPath(Rect rect, double amp, int bumps) {
  final path = Path();
  void side(Offset a, Offset b, Offset outward, bool first) {
    const n = 60;
    for (var i = 0; i <= n; i++) {
      final f = i / n;
      final base = Offset.lerp(a, b, f)!;
      final wave = math.sin(f * bumps * math.pi * 2) * amp;
      final p = base + outward * wave;
      if (first && i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
  }

  side(rect.topLeft, rect.topRight, const Offset(0, -1), true);
  side(rect.topRight, rect.bottomRight, const Offset(1, 0), false);
  side(rect.bottomRight, rect.bottomLeft, const Offset(0, 1), false);
  side(rect.bottomLeft, rect.topLeft, const Offset(-1, 0), false);
  path.close();
  return path;
}

void _lace(Canvas canvas, Size size, Rect photo, double u) {
  _mat(canvas, size, photo, _paperWhite);
  _grain(canvas, Offset.zero & size, u, color: const Color(0x10000000));
  final band = math.min(photo.left, photo.top);
  final amp = band * .26;
  final bumps = math.max(6, (photo.width / (band * 1.35)).round());
  final scallop = _wavyRectPath(photo, amp, bumps);
  canvas.drawPath(
    scallop.shift(Offset(0, u * .004)),
    Paint()..color = const Color(0x33000000)..maskFilter = MaskFilter.blur(BlurStyle.normal, u * .010),
  );
  canvas.drawPath(scallop, Paint()..color = _paperWhite);
  canvas.drawPath(
    scallop,
    Paint()..style = PaintingStyle.stroke..strokeWidth = math.max(1, u * .0028)..color = const Color(0x2E000000),
  );
  final holes = Paint()..color = const Color(0x1A000000);
  const n = 90;
  for (var i = 0; i < n; i++) {
    final t = i / n * 4;
    final side = t.floor() % 4;
    final f = t - t.floorToDouble();
    Offset base;
    Offset outward;
    switch (side) {
      case 0:
        base = Offset.lerp(photo.topLeft, photo.topRight, f)!;
        outward = const Offset(0, -1);
        break;
      case 1:
        base = Offset.lerp(photo.topRight, photo.bottomRight, f)!;
        outward = const Offset(1, 0);
        break;
      case 2:
        base = Offset.lerp(photo.bottomRight, photo.bottomLeft, f)!;
        outward = const Offset(0, 1);
        break;
      default:
        base = Offset.lerp(photo.bottomLeft, photo.topLeft, f)!;
        outward = const Offset(-1, 0);
    }
    final p = base + outward * (amp * .55);
    canvas.drawCircle(p, band * .055, holes);
  }
  canvas.drawPath(
    _wavyRectPath(photo.deflate(band * .70), amp * .55, math.max(5, bumps - 2)),
    Paint()..style = PaintingStyle.stroke..strokeWidth = math.max(1, u * .0022)..color = const Color(0x1F000000),
  );
  _stroke(canvas, _padded(Offset.zero & size, u * .006), math.max(1, u * .0028), const Color(0x1A000000));
}

void _rosePetals(Canvas canvas, Size size, double u) {
  final rng = math.Random(97);
  final w = size.width, h = size.height;
  const tones = <Color>[Color(0xFFF9A8D4), Color(0xFFF472B6), Color(0xFFFB7185), Color(0xFFE11D48), Color(0xFFFECDD3)];
  for (var i = 0; i < 46; i++) {
    final x = rng.nextDouble() * w;
    final y = rng.nextDouble() * h;
    final edge = math.min(math.min(x, w - x), math.min(y, h - y));
    if (edge > u * .26) continue;
    final depth = 1 - edge / (u * .26);
    final len = u * (.018 + rng.nextDouble() * .026) * (.55 + depth);
    final angle = rng.nextDouble() * math.pi * 2;
    final tone = tones[rng.nextInt(tones.length)];
    final path = _petalPath(Offset(x, y), len, len * .58, angle);
    canvas.drawPath(path.shift(Offset(0, len * .12)), Paint()..color = const Color(0x33000000)..maskFilter = MaskFilter.blur(BlurStyle.normal, len * .35));
    canvas.drawPath(
      path,
      Paint()..shader = ui.Gradient.linear(Offset(x, y), Offset(x + math.cos(angle) * len, y + math.sin(angle) * len), [Color.lerp(tone, Colors.white, .35)!, Color.lerp(tone, Colors.black, .18)!]),
    );
    canvas.drawLine(
      Offset(x, y),
      Offset(x + math.cos(angle) * len, y + math.sin(angle) * len),
      Paint()..strokeWidth = math.max(.5, len * .035)..color = Colors.white.withValues(alpha: .30),
    );
  }
}

void _leaves(Canvas canvas, Size size, double u) {
  void cluster(Offset anchor, double s, double angle) {
    canvas.save();
    canvas.translate(anchor.dx, anchor.dy);
    canvas.rotate(angle);
    const base = Color(0xFF3F7A55);
    _leaf(canvas, Offset(0, 0), s, .30, s * .30, Color.lerp(base, Colors.black, .10)!);
    _leaf(canvas, Offset(s * .10, s * .10), s * .82, .95, s * .26, Color.lerp(base, Colors.white, .10)!);
    _leaf(canvas, Offset(s * .06, s * .22), s * .66, 1.65, s * .22, Color.lerp(base, Colors.black, .20)!);
    _leaf(canvas, Offset(s * .16, s * .34), s * .52, 2.35, s * .18, const Color(0xFF6BA37A));
    canvas.restore();
  }

  cluster(Offset(size.width * .01, size.height * .01), u * .40, 0);
  cluster(Offset(size.width * .99, size.height * .99), u * .40, math.pi);
  cluster(Offset(size.width * .99, size.height * .02), u * .26, math.pi / 2);
  cluster(Offset(size.width * .02, size.height * .96), u * .22, -math.pi / 2);
}

void _flowers(Canvas canvas, Size size, double u) {
  void stem(Offset from, Offset to) {
    final p = Path()..moveTo(from.dx, from.dy);
    p.quadraticBezierTo((from.dx + to.dx) / 2 + u * .04, (from.dy + to.dy) / 2, to.dx, to.dy);
    canvas.drawPath(p, Paint()..style = PaintingStyle.stroke..strokeWidth = math.max(1, u * .006)..color = const Color(0xFF5C8A63));
  }

  const pinks = <Color>[Color(0xFFF9A8D4), Color(0xFFFBCFE8), Color(0xFFE9D5FF)];
  const corals = <Color>[Color(0xFFFDBA74), Color(0xFFFCA5A5), Color(0xFFFDE68A)];
  final spots = <List<double>>[
    [.06, .05, .105, 0],
    [.22, .02, .075, 1],
    [.94, .94, .105, 2],
    [.78, .97, .072, 0],
    [.96, .16, .070, 2],
    [.03, .82, .066, 1],
  ];
  for (final spot in spots) {
    final c = Offset(size.width * spot[0], size.height * spot[1]);
    final r = u * spot[2];
    stem(c, c + Offset(r * 1.6, r * 1.9));
    _leaf(canvas, c + Offset(r * .5, r * .7), r * 1.15, math.pi * .8, r * .34, const Color(0xFF6BA37A));
    final tone = pinks[spot[3].toInt() % pinks.length];
    _flower(canvas, c, r, tone, const Color(0xFFF5B942), petals: 6, rotation: spot[0] * 9);
  }
  _flower(canvas, Offset(size.width * .50, size.height * .985), u * .060, corals[0], const Color(0xFFC2410C), petals: 7, rotation: .4);
  _flower(canvas, Offset(size.width * .42, size.height * .015), u * .050, corals[1], const Color(0xFFB45309), petals: 5, rotation: 1.1);
}

void _petals(Canvas canvas, Size size, double u) {
  final rng = math.Random(103);
  final w = size.width, h = size.height;
  const tones = <Color>[Color(0xFFFDE68A), Color(0xFFFBCFE8), Color(0xFFFCA5A5), Color(0xFFFFE4E6)];
  for (var i = 0; i < 52; i++) {
    final x = rng.nextDouble() * w;
    final y = rng.nextDouble() * h;
    final edge = math.min(math.min(x, w - x), math.min(y, h - y));
    if (edge > u * .22) continue;
    final depth = 1 - edge / (u * .22);
    final len = u * (.012 + rng.nextDouble() * .020) * (.5 + depth);
    final angle = rng.nextDouble() * math.pi * 2;
    final tone = tones[rng.nextInt(tones.length)];
    final path = _petalPath(Offset(x, y), len, len * .62, angle);
    canvas.drawPath(path, Paint()..color = Color.lerp(tone, Colors.black, .20)!.withValues(alpha: .30));
    canvas.drawPath(
      path,
      Paint()..shader = ui.Gradient.linear(Offset(x, y), Offset(x + math.cos(angle) * len, y + math.sin(angle) * len), [tone, Color.lerp(tone, Colors.black, .16)!]),
    );
  }
}

void _frond(Canvas canvas, Offset base, double len, double angle, double u, Color color) {
  final tip = base + Offset(math.cos(angle) * len, math.sin(angle) * len);
  final ctrl = base + Offset(math.cos(angle - .35) * len * .6, math.sin(angle - .35) * len * .6);
  final spine = Path()..moveTo(base.dx, base.dy)..quadraticBezierTo(ctrl.dx, ctrl.dy, tip.dx, tip.dy);
  canvas.drawPath(spine, Paint()..style = PaintingStyle.stroke..strokeWidth = math.max(1, u * .004)..color = Color.lerp(color, Colors.black, .25)!);
  for (var i = 1; i < 13; i++) {
    final t = i / 13;
    final p = _quadPoint(base, ctrl, tip, t);
    final leafLen = len * .30 * math.sin(math.pi * t) + len * .05;
    for (final side in [-1.0, 1.0]) {
      final a = angle + side * (1.05 - t * .25);
      final leaf = _petalPath(p, leafLen, leafLen * .22, a);
      canvas.drawPath(
        leaf,
        Paint()..shader = ui.Gradient.linear(p, p + Offset(math.cos(a) * leafLen, math.sin(a) * leafLen), [Color.lerp(color, Colors.white, .22)!, Color.lerp(color, Colors.black, .28)!]),
      );
    }
  }
}

Offset _quadPoint(Offset a, Offset b, Offset c, double t) {
  final mt = 1 - t;
  return Offset(
    mt * mt * a.dx + 2 * mt * t * b.dx + t * t * c.dx,
    mt * mt * a.dy + 2 * mt * t * b.dy + t * t * c.dy,
  );
}

void _tropical(Canvas canvas, Size size, double u) {
  const deep = Color(0xFF1F6B4A);
  _frond(canvas, Offset(0, size.height * .06), u * .46, -.30, u, deep);
  _frond(canvas, Offset(0, size.height * .02), u * .34, .18, u, const Color(0xFF2E8B62));
  _frond(canvas, Offset(size.width, size.height * .94), u * .46, math.pi + .30, u, const Color(0xFF25784F));
  _frond(canvas, Offset(size.width, size.height * .98), u * .34, math.pi - .18, u, const Color(0xFF35A072));
  final leaf = _petalPath(Offset(size.width * .98, size.height * .06), u * .30, u * .13, math.pi * .78);
  canvas.drawPath(
    leaf,
    Paint()..shader = ui.Gradient.linear(Offset(size.width * .98, size.height * .06), Offset(size.width * .72, size.height * .30), const [Color(0xFF4CAF7D), Color(0xFF1B5E43)]),
  );
  for (var i = 1; i < 5; i++) {
    final t = i / 5;
    canvas.drawLine(
      Offset(size.width * .975 - u * .02, size.height * .06 + u * .015),
      Offset(size.width * .975 - u * (.05 + t * .16), size.height * .06 + u * (.02 + t * .12)),
      Paint()..strokeWidth = math.max(.6, u * .0022)..color = const Color(0x33FFFFFF),
    );
  }
}

void _ocean(Canvas canvas, Size size, double u) {
  final w = size.width;
  final layers = <List<Object>>[
    [size.height * .985, u * .10, const Color(0xFF0E7490), const Color(0xFF0891B2)],
    [size.height * .945, u * .075, const Color(0xFF0891B2), const Color(0xFF22D3EE)],
    [size.height * .905, u * .055, const Color(0xFF22D3EE), const Color(0xFFA5F3FC)],
  ];
  for (var i = 0; i < layers.length; i++) {
    final baseY = layers[i][0] as double;
    final amp = layers[i][1] as double;
    final a = layers[i][2] as Color;
    final b = layers[i][3] as Color;
    final path = Path()..moveTo(0, size.height);
    path.lineTo(0, baseY);
    const steps = 48;
    for (var s = 0; s <= steps; s++) {
      final t = s / steps;
      final y = baseY - math.sin(t * math.pi * 2 + i * 1.2) * amp * .35 - math.sin(t * math.pi * 6 + i) * amp * .12;
      path.lineTo(w * t, y);
    }
    path.lineTo(w, size.height);
    path.close();
    canvas.drawPath(path, Paint()..shader = ui.Gradient.linear(Offset(0, baseY - amp), Offset(0, size.height), [a, b]));
    canvas.drawPath(
      path,
      Paint()..style = PaintingStyle.stroke..strokeWidth = math.max(1, u * .0035)..color = Colors.white.withValues(alpha: i == 2 ? .45 : .20),
    );
  }
  for (var i = 0; i < 26; i++) {
    final rng = math.Random(200 + i);
    final x = rng.nextDouble() * w;
    final y = size.height - u * (.012 + rng.nextDouble() * .075);
    final r = u * (.004 + rng.nextDouble() * .008);
    canvas.drawCircle(Offset(x, y), r, Paint()..color = Colors.white.withValues(alpha: .55));
  }
}

void _sunset(Canvas canvas, Size size, double u) {
  final sunY = size.height * .90;
  canvas.drawRect(
    Rect.fromLTRB(0, sunY - u * .26, size.width, size.height),
    Paint()
      ..shader = ui.Gradient.linear(
        Offset(0, sunY - u * .26),
        Offset(0, size.height),
        [const Color(0x00F97316), const Color(0x66F97316), const Color(0xCCDB2777), const Color(0xFF6D28D9)],
        const [0, .35, .72, 1],
      ),
  );
  final sun = Offset(size.width * .5, sunY - u * .03);
  canvas.drawCircle(sun, u * .115, Paint()..color = const Color(0x66FDE047)..maskFilter = MaskFilter.blur(BlurStyle.normal, u * .05));
  canvas.drawCircle(
    sun,
    u * .080,
    Paint()..shader = ui.Gradient.radial(sun, u * .085, const [Color(0xFFFFF7C2), Color(0xFFFBBF24), Color(0xFFF97316)], const [0, .55, 1]),
  );
  for (var i = 0; i < 5; i++) {
    final y = sunY + u * (.012 + i * .022);
    canvas.drawLine(
      Offset(sun.dx - u * (.10 - i * .012), y),
      Offset(sun.dx + u * (.10 - i * .012), y),
      Paint()..strokeWidth = math.max(1, u * .005)..color = Colors.white.withValues(alpha: .18 - i * .02),
    );
  }
  final bird = Paint()..style = PaintingStyle.stroke..strokeWidth = math.max(1, u * .0035);
  for (var i = 0; i < 3; i++) {
    final c = Offset(size.width * (.20 + i * .16), u * (.10 + i * .035));
    final s = u * (.018 + i * .004);
    final path = Path()
      ..moveTo(c.dx - s, c.dy)
      ..quadraticBezierTo(c.dx - s * .4, c.dy - s * .5, c.dx, c.dy)
      ..quadraticBezierTo(c.dx + s * .4, c.dy - s * .5, c.dx + s, c.dy);
    canvas.drawPath(path, bird..color = const Color(0xAA3B0764));
  }
}

void _eucalyptus(Canvas canvas, Size size, double u) {
  void branch(Offset from, double len, double angle, {bool flip = false}) {
    canvas.save();
    canvas.translate(from.dx, from.dy);
    canvas.rotate(angle);
    final spine = Path()..moveTo(0, 0)..quadraticBezierTo(len * .32, len * .10, len, len * .05);
    canvas.drawPath(spine, Paint()..style = PaintingStyle.stroke..strokeWidth = math.max(1, u * .005)..color = const Color(0xFF7E9E8B));
    for (var i = 1; i <= 7; i++) {
      final t = i / 8;
      final p = _quadPoint(Offset.zero, Offset(len * .32, len * .10), Offset(len, len * .05), t);
      final r = len * (.11 - t * .045);
      for (final side in [-1.0, 1.0]) {
        final c = p + Offset(0, side * r * 1.25);
        canvas.drawOval(
          Rect.fromCenter(center: c + Offset(0, r * .12), width: r * 1.9, height: r * 2.3),
          Paint()..color = const Color(0x33000000),
        );
        canvas.drawOval(
          Rect.fromCenter(center: c, width: r * 1.9, height: r * 2.3),
          Paint()..shader = ui.Gradient.linear(c + Offset(-r, -r), c + Offset(r, r), [const Color(0xFFCFE0D6), const Color(0xFF6E9179)]),
        );
        canvas.drawOval(
          Rect.fromCenter(center: c + Offset(-r * .25, -r * .35), width: r * .8, height: r * .9),
          Paint()..color = Colors.white.withValues(alpha: .30),
        );
      }
    }
    canvas.restore();
  }

  branch(Offset(-u * .02, u * .04), u * .52, .45);
  branch(Offset(size.width + u * .02, size.height - u * .04), u * .52, math.pi + .45);
  branch(Offset(size.width + u * .01, u * .02), u * .34, math.pi * .72);
}

void _neon(Canvas canvas, Size size, Rect photo, double u, Color color) {
  final rr = RRect.fromRectAndRadius(photo.deflate(u * .020), Radius.circular(u * .045));
  canvas.drawRRect(rr, Paint()..color = color.withValues(alpha: .10)..maskFilter = MaskFilter.blur(BlurStyle.normal, u * .045));
  canvas.drawRRect(
    rr,
    Paint()..style = PaintingStyle.stroke..strokeWidth = u * .020..color = color.withValues(alpha: .55)..maskFilter = MaskFilter.blur(BlurStyle.normal, u * .030),
  );
  canvas.drawRRect(
    rr,
    Paint()..style = PaintingStyle.stroke..strokeWidth = u * .011..color = color,
  );
  canvas.drawRRect(
    rr.deflate(u * .004),
    Paint()..style = PaintingStyle.stroke..strokeWidth = u * .0045..color = Color.lerp(color, Colors.white, .72)!,
  );
  canvas.drawRRect(
    rr.inflate(u * .012),
    Paint()..style = PaintingStyle.stroke..strokeWidth = u * .006..color = color.withValues(alpha: .28)..maskFilter = MaskFilter.blur(BlurStyle.normal, u * .014),
  );
}

void _rainbow(Canvas canvas, Size size, Rect photo, double u) {
  final rr = RRect.fromRectAndRadius(photo.deflate(u * .018), Radius.circular(u * .055));
  final shader = ui.Gradient.sweep(
    rr.center,
    const [Color(0xFFFF3D7F), Color(0xFFFFA23D), Color(0xFFFFE83D), Color(0xFF3DFFB0), Color(0xFF3DC9FF), Color(0xFF9D3DFF), Color(0xFFFF3D7F)],
    const [0, .16, .33, .5, .66, .83, 1],
  );
  canvas.drawRRect(rr, Paint()..shader = shader..maskFilter = MaskFilter.blur(BlurStyle.normal, u * .030));
  canvas.drawRRect(rr, Paint()..style = PaintingStyle.stroke..strokeWidth = u * .020..shader = shader);
  canvas.drawRRect(
    rr.deflate(u * .005),
    Paint()..style = PaintingStyle.stroke..strokeWidth = u * .005..color = Colors.white.withValues(alpha: .55),
  );
}

void _sparkle(Canvas canvas, Size size, double u) {
  final rng = math.Random(131);
  final w = size.width, h = size.height;
  for (var i = 0; i < 34; i++) {
    final x = rng.nextDouble() * w;
    final y = rng.nextDouble() * h;
    final edge = math.min(math.min(x, w - x), math.min(y, h - y));
    if (edge > u * .20) continue;
    final depth = 1 - edge / (u * .20);
    final s = u * (.012 + rng.nextDouble() * .022) * (.5 + depth);
    final star = _starPath(Offset(x, y), s, points: 4, inner: .18);
    canvas.drawPath(star, Paint()..color = const Color(0x88FFF6C9)..maskFilter = MaskFilter.blur(BlurStyle.normal, s * .7));
    canvas.drawPath(star, Paint()..color = const Color(0xFFFFF3C4));
    canvas.drawCircle(Offset(x, y), s * .16, Paint()..color = Colors.white);
  }
  for (var i = 0; i < 40; i++) {
    final x = rng.nextDouble() * w;
    final y = rng.nextDouble() * h;
    final edge = math.min(math.min(x, w - x), math.min(y, h - y));
    if (edge > u * .24) continue;
    canvas.drawCircle(Offset(x, y), u * (.002 + rng.nextDouble() * .004), Paint()..color = Colors.white.withValues(alpha: .30 + rng.nextDouble() * .5));
  }
}

void _garland(Canvas canvas, Size size, double u) {
  final y0 = size.height * .02;
  final sag = size.height * .075;
  final path = Path()..moveTo(-u * .02, y0);
  path.quadraticBezierTo(size.width * .5, y0 + sag * 2, size.width + u * .02, y0);
  canvas.drawPath(path, Paint()..style = PaintingStyle.stroke..strokeWidth = math.max(1, u * .006)..color = const Color(0xFF1F4D33));
  final rng = math.Random(151);
  for (var i = 0; i <= 70; i++) {
    final t = i / 70;
    final p = _quadPoint(Offset(-u * .02, y0), Offset(size.width * .5, y0 + sag * 2), Offset(size.width + u * .02, y0), t);
    final spread = u * .030;
    final a = rng.nextDouble() * math.pi * 2;
    final q = p + Offset(math.cos(a) * spread * .5, math.sin(a) * spread * .4 + u * .006);
    canvas.drawLine(p, q, Paint()..strokeWidth = math.max(.8, u * .0035)..color = Color.lerp(const Color(0xFF2E7D52), const Color(0xFF0F3322), rng.nextDouble())!);
  }
  const bulbs = <Color>[Color(0xFFFFE082), Color(0xFFFF8A65), Color(0xFF80DEEA), Color(0xFFF48FB1)];
  for (var i = 0; i < 9; i++) {
    final t = (i + .5) / 9;
    final p = _quadPoint(Offset(-u * .02, y0), Offset(size.width * .5, y0 + sag * 2), Offset(size.width + u * .02, y0), t);
    final c = p + Offset(0, sag * .55 + u * .010);
    final color = bulbs[i % bulbs.length];
    canvas.drawCircle(c, u * .014, Paint()..color = color.withValues(alpha: .45)..maskFilter = MaskFilter.blur(BlurStyle.normal, u * .022));
    canvas.drawCircle(c, u * .010, Paint()..color = color);
    canvas.drawCircle(c + Offset(-u * .003, -u * .003), u * .0035, Paint()..color = Colors.white.withValues(alpha: .85));
  }
}

void _bauble(Canvas canvas, Offset c, double r, Color color, {double cap = 1}) {
  canvas.drawCircle(c + Offset(0, r * .18), r, Paint()..color = const Color(0x33000000)..maskFilter = MaskFilter.blur(BlurStyle.normal, r * .45));
  canvas.drawRect(Rect.fromCenter(center: c + Offset(0, -r * 1.06), width: r * .34, height: r * .22), Paint()..color = const Color(0xFFC9A46A));
  canvas.drawCircle(
    c,
    r,
    Paint()..shader = ui.Gradient.radial(c + Offset(-r * .35, -r * .40), r * 1.9, [Color.lerp(color, Colors.white, .55)!, color, Color.lerp(color, Colors.black, .35)!], const [0, .5, 1]),
  );
  canvas.drawArc(
    Rect.fromCircle(center: c, radius: r * .68),
    -.9,
    1.9,
    false,
    Paint()..style = PaintingStyle.stroke..strokeWidth = math.max(.8, r * .26)..color = Colors.white.withValues(alpha: .30 * cap),
  );
  canvas.drawOval(
    Rect.fromCenter(center: c + Offset(-r * .34, -r * .38), width: r * .34, height: r * .52),
    Paint()..color = Colors.white.withValues(alpha: .55),
  );
}

void _christmas(Canvas canvas, Size size, double u) {
  _garland(canvas, size, u);
  _bauble(canvas, Offset(size.width * .06, size.height * .10), u * .050, const Color(0xFFD32F2F));
  _bauble(canvas, Offset(size.width * .20, size.height * .17), u * .034, const Color(0xFFF9A825));
  _bauble(canvas, Offset(size.width * .93, size.height * .92), u * .048, const Color(0xFFB71C1C));
  _bauble(canvas, Offset(size.width * .80, size.height * .86), u * .030, const Color(0xFF2E7D32));
  final rng = math.Random(163);
  for (var i = 0; i < 30; i++) {
    final x = rng.nextDouble() * size.width;
    final y = rng.nextDouble() * size.height;
    final edge = math.min(math.min(x, size.width - x), math.min(y, size.height - y));
    if (edge > u * .09) continue;
    canvas.drawCircle(Offset(x, y), u * (.003 + rng.nextDouble() * .004), Paint()..color = const Color(0xFFFFFFFF).withValues(alpha: .35 + rng.nextDouble() * .4));
  }
}

void _snowflake(Canvas canvas, Offset c, double r, Color color, {double stroke = 1}) {
  final paint = Paint()
    ..color = color
    ..strokeWidth = math.max(.6, r * .10 * stroke)
    ..strokeCap = StrokeCap.round
    ..style = PaintingStyle.stroke;
  for (var i = 0; i < 6; i++) {
    final a = i * math.pi / 3;
    final tip = c + Offset(math.cos(a) * r, math.sin(a) * r);
    canvas.drawLine(c, tip, paint);
    final mid = c + Offset(math.cos(a) * r * .62, math.sin(a) * r * .62);
    for (final side in [-.7, .7]) {
      final ba = a + side;
      canvas.drawLine(mid, mid + Offset(math.cos(ba) * r * .3, math.sin(ba) * r * .3), paint);
    }
    canvas.drawCircle(tip, r * .07, Paint()..color = color);
  }
}

void _snow(Canvas canvas, Size size, double u) {
  canvas.drawRect(
    Offset.zero & size,
    Paint()
      ..shader = ui.Gradient.radial(
        Offset(0, 0),
        size.longestSide * .75,
        [const Color(0x55BFE3FF), const Color(0x00000000)],
        const [0, 1],
      ),
  );
  final rng = math.Random(179);
  final w = size.width, h = size.height;
  for (var i = 0; i < 40; i++) {
    final x = rng.nextDouble() * w;
    final y = rng.nextDouble() * h;
    final edge = math.min(math.min(x, w - x), math.min(y, h - y));
    if (edge > u * .26) continue;
    final depth = 1 - edge / (u * .26);
    final r = u * (.010 + rng.nextDouble() * .022) * (.5 + depth);
    _snowflake(canvas, Offset(x, y), r, Colors.white.withValues(alpha: .35 + depth * .55), stroke: .9);
  }
  for (var i = 0; i < 26; i++) {
    canvas.drawCircle(
      Offset(rng.nextDouble() * w, rng.nextDouble() * h),
      u * (.003 + rng.nextDouble() * .005),
      Paint()..color = Colors.white.withValues(alpha: .30 + rng.nextDouble() * .45),
    );
  }
}

void _gold(Canvas canvas, Size size, Rect photo, double u) {
  final rect = Offset.zero & size;
  final foil = Paint()
    ..shader = ui.Gradient.linear(
      rect.topLeft,
      rect.bottomRight,
      const [Color(0xFF8C5E1A), Color(0xFFF5D77A), Color(0xFFC9973B), Color(0xFFFFF0B8), Color(0xFFB07C22), Color(0xFFF5D77A), Color(0xFF8C5E1A)],
      const [0, .16, .34, .52, .70, .86, 1],
    );
  final band = Path()
    ..fillType = PathFillType.evenOdd
    ..addRect(rect)
    ..addRect(photo);
  canvas.drawPath(band, foil);
  final rng = math.Random(193);
  for (var i = 0; i < 90; i++) {
    final x = rng.nextDouble() * size.width;
    final y = rng.nextDouble() * size.height;
    final inside = x > photo.left && x < photo.right && y > photo.top && y < photo.bottom;
    if (inside) continue;
    canvas.drawCircle(
      Offset(x, y),
      u * (.0015 + rng.nextDouble() * .004),
      Paint()..color = (rng.nextBool() ? Colors.white : const Color(0xFF7A4C10)).withValues(alpha: .18 + rng.nextDouble() * .25),
    );
  }
  _bevel(canvas, _padded(rect, u * .008), u * .010, light: const Color(0x99FFF6CF), dark: const Color(0x77000000));
  _bevel(canvas, _padded(photo, u * .012), u * .010, light: const Color(0x99FFF6CF), dark: const Color(0x77000000));
  _stroke(canvas, _padded(photo, u * .008), math.max(1, u * .0035), const Color(0x66000000));
  _stroke(canvas, photo, math.max(1, u * .0025), const Color(0x33000000));
  final s = u * .13;
  _filigree(canvas, photo.topLeft, s, const Color(0xFF6B4410), fx: false, fy: false);
  _filigree(canvas, photo.topRight, s, const Color(0xFF6B4410), fx: true);
  _filigree(canvas, photo.bottomLeft, s, const Color(0xFF6B4410), fy: true);
  _filigree(canvas, photo.bottomRight, s, const Color(0xFF6B4410), fx: true, fy: true);
}

void _lights(Canvas canvas, Size size, double u) {
  const bulbs = <Color>[Color(0xFFFF5252), Color(0xFFFFD740), Color(0xFF69F0AE), Color(0xFF40C4FF), Color(0xFFE040FB)];
  final y0 = size.height * .022;
  final sag = size.height * .052;
  final path = Path()..moveTo(0, y0);
  path.quadraticBezierTo(size.width * .5, y0 + sag * 2, size.width, y0);
  canvas.drawPath(path, Paint()..style = PaintingStyle.stroke..strokeWidth = math.max(1, u * .0035)..color = const Color(0x88303336));
  const count = 11;
  for (var i = 0; i < count; i++) {
    final t = (i + .5) / count;
    final p = _quadPoint(Offset(0, y0), Offset(size.width * .5, y0 + sag * 2), Offset(size.width, y0), t);
    final c = p + Offset(0, u * .020);
    final color = bulbs[i % bulbs.length];
    canvas.drawCircle(c, u * .022, Paint()..color = color.withValues(alpha: .30)..maskFilter = MaskFilter.blur(BlurStyle.normal, u * .026));
    canvas.drawCircle(c, u * .013, Paint()..shader = ui.Gradient.radial(c + Offset(-u * .004, -u * .004), u * .016, [const Color(0xFFFFFFFF), color], const [0, 1]));
    canvas.drawCircle(c + Offset(-u * .004, -u * .005), u * .0045, Paint()..color = Colors.white.withValues(alpha: .9));
  }
}

void _storyRing(Canvas canvas, Size size, Rect photo, double u) {
  final rr = RRect.fromRectAndRadius(photo.deflate(u * .030), Radius.circular(u * .085));
  final shader = ui.Gradient.sweep(
    rr.center,
    const [Color(0xFFFFDD55), Color(0xFFFF5433), Color(0xFFC837AB), Color(0xFF7B2FF7), Color(0xFF3EC6FF), Color(0xFFFFDD55)],
    const [0, .18, .40, .62, .82, 1],
    TileMode.clamp,
    math.pi * .82,
    math.pi * 2.16,
  );
  canvas.drawRRect(rr, Paint()..shader = shader..maskFilter = MaskFilter.blur(BlurStyle.normal, u * .022));
  canvas.drawRRect(rr, Paint()..style = PaintingStyle.stroke..strokeWidth = u * .019..shader = shader);
  canvas.drawRRect(
    rr.deflate(u * .012),
    Paint()..style = PaintingStyle.stroke..strokeWidth = math.max(1.2, u * .0055)..color = Colors.white.withValues(alpha: .92),
  );
}

// ------------------------------------------------------------- photo usage

/// Draws [image] inside [frame], covering the whole [size] canvas.
void paintFramedPhoto(
  Canvas canvas,
  Size size,
  SnoopFrame frame,
  ui.Image image, {
  String caption = '',
  Color captionColor = const Color(0xFF26232B),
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

/// Miniature used by the frame pickers. When [image] is given the thumbnail
/// shows the real photo inside the frame, which is how the frame will look.
class SnoopFrameThumb extends StatelessWidget {
  const SnoopFrameThumb({super.key, required this.frame, this.size = 58, this.selected = false, this.radius = 12, this.image});

  final SnoopFrame frame;
  final double size;
  final bool selected;
  final double radius;
  final ui.Image? image;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: selected ? const Color(0xFF8B5CF6) : Colors.white24, width: selected ? 2 : 1),
        boxShadow: selected ? [BoxShadow(color: const Color(0xFF8B5CF6).withValues(alpha: .35), blurRadius: 10, spreadRadius: 1)] : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius - 1),
        child: CustomPaint(painter: _SnoopFrameThumbPainter(frame, image)),
      ),
    );
  }
}

class _SnoopFrameThumbPainter extends CustomPainter {
  const _SnoopFrameThumbPainter(this.frame, this.image);

  final SnoopFrame frame;
  final ui.Image? image;

  @override
  void paint(Canvas canvas, Size size) {
    final image = this.image;
    if (image != null) {
      paintFramedPhoto(canvas, size, frame, image);
      return;
    }
    final rect = Offset.zero & size;
    if (frame == SnoopFrame.none) {
      canvas.drawRect(rect, Paint()..color = const Color(0xFF2A2138));
      return;
    }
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
  bool shouldRepaint(_SnoopFrameThumbPainter oldDelegate) => oldDelegate.frame != frame || oldDelegate.image != image;
}
Path _wavyEdges(Rect rect, double amp, int seed) {
  final rng = math.Random(seed);
  final path = Path();
  const steps = 26;
  path.moveTo(rect.left, rect.top);
  for (var i = 1; i <= steps; i++) {
    final t = i / steps;
    path.lineTo(rect.left + rect.width * t, rect.top + (rng.nextDouble() - .5) * amp);
  }
  for (var i = 1; i <= steps; i++) {
    final t = i / steps;
    path.lineTo(rect.right + (rng.nextDouble() - .5) * amp, rect.top + rect.height * t);
  }
  for (var i = 1; i <= steps; i++) {
    final t = 1 - i / steps;
    path.lineTo(rect.left + rect.width * t, rect.bottom + (rng.nextDouble() - .5) * amp);
  }
  for (var i = 1; i <= steps; i++) {
    final t = 1 - i / steps;
    path.lineTo(rect.left + (rng.nextDouble() - .5) * amp, rect.top + rect.height * t);
  }
  path.close();
  return path;
}
