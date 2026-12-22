import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';

/// Ekran kısa bir telefonda sığmazsa kaydırılabilsin, uzun telefonda ise
/// alttaki butonlar en alta yapışsın diye kullanılan sarmalayıcı.
class FillScroll extends StatelessWidget {
  const FillScroll({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(24, 16, 24, 24),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        padding: padding,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: math.max(0.0, box.maxHeight - padding.vertical),
          ),
          child: IntrinsicHeight(child: child),
        ),
      ),
    );
  }
}

/// Büyük, eldivenle basılabilen ana buton.
class BigButton extends StatelessWidget {
  const BigButton({
    super.key,
    required this.label,
    required this.onTap,
    this.bg = MC.yellow,
    this.fg = MC.asphalt,
    this.height = 76,
    this.fontSize = 28,
    this.trailing,
    this.outline = false,
    this.center = false,
    this.fill = Colors.transparent,
  });

  /// Çerçeveli butonun iç rengi (arkası görünmesin diye).
  final Color fill;
  final String label;
  final VoidCallback? onTap;
  final Color bg;
  final Color fg;
  final double height;
  final double fontSize;
  final Widget? trailing;
  final bool outline;
  final bool center;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: outline ? fill : bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: outline ? BorderSide(color: fg, width: 2) : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: height,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              mainAxisAlignment:
                  center ? MainAxisAlignment.center : MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    label,
                    style: MC.display(fontSize, color: fg),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (trailing != null) trailing!,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Yuvarlak ikon butonu (geri, profil, ayrıl...).
class RoundIcon extends StatelessWidget {
  const RoundIcon({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.bg = MC.card,
    this.fg = MC.white,
    this.size = 44,
    this.radius = 22,
    this.borderColor,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final Color bg;
  final Color fg;
  final double size;
  final double radius;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: bg,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: borderColor == null
              ? BorderSide.none
              : BorderSide(color: borderColor!, width: 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: size,
            height: size,
            child: Icon(icon, color: fg, size: size * 0.5),
          ),
        ),
      ),
    );
  }
}

/// Harfli yuvarlak profil resmi.
class Avatar extends StatelessWidget {
  const Avatar(
    this.letter, {
    super.key,
    this.size = 40,
    this.bg = MC.card,
    this.fg = MC.white,
    this.ring,
    this.glow = false,
  });

  final String letter;
  final double size;
  final Color bg;
  final Color fg;
  final Color? ring;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: ring == null ? null : Border.all(color: ring!, width: 3),
        boxShadow: glow
            ? [BoxShadow(color: MC.yellow.withValues(alpha: 0.28), spreadRadius: 6)]
            : null,
      ),
      child: Text(letter, style: MC.display(size * 0.45, color: fg, spacing: 0)),
    );
  }
}

/// Kesikli yol şeridi. Dikey kullanıldığında yüksekliğini dışarıdan alır.
class DashedLane extends StatelessWidget {
  const DashedLane({
    super.key,
    this.color = MC.yellow,
    this.thickness = 6,
    this.dash = 40,
    this.gap = 32,
  });

  final Color color;
  final double thickness;
  final double dash;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashPainter(color, dash, gap),
      child: SizedBox(width: thickness, height: double.infinity),
    );
  }
}

class _DashPainter extends CustomPainter {
  _DashPainter(this.color, this.dash, this.gap);

  final Color color;
  final double dash;
  final double gap;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final radius = Radius.circular(size.width / 2);
    for (double y = 0; y < size.height; y += dash + gap) {
      final end = math.min(y + dash, size.height);
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(0, y, size.width, end - y), radius),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DashPainter old) =>
      old.color != color || old.dash != dash || old.gap != gap;
}

/// Küçük durum etiketi ("BAĞLI", "CANLI" gibi).
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.text,
    required this.color,
    this.bg,
    this.dot = true,
  });

  final String text;
  final Color color;
  final Color? bg;
  final bool dot;

  @override
  Widget build(BuildContext context) {
    final content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (dot) ...[
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
        ],
        Text(text, style: MC.label(14, color: color, spacing: 1)),
      ],
    );
    if (bg == null) return content;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
      child: content,
    );
  }
}

/// Ekranın üstündeki "geri + başlık" satırı.
class BackHeader extends StatelessWidget {
  const BackHeader({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        RoundIcon(
          icon: Icons.arrow_back_rounded,
          label: 'Geri',
          onTap: () => Navigator.of(context).maybePop(),
        ),
        const SizedBox(width: 12),
        Flexible(child: Text(title, style: MC.label(15))),
      ],
    );
  }
}

/// Alt köşesi kare, üstü yarım daire "kilometre taşı" biçimli kutu.
class KmStone extends StatelessWidget {
  const KmStone({super.key, required this.code, this.width = 150});

  final String code;
  final double width;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      padding: const EdgeInsets.fromLTRB(0, 30, 0, 16),
      decoration: BoxDecoration(
        color: MC.yellow,
        border: Border.all(color: MC.white, width: 4),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(width / 2),
          topRight: Radius.circular(width / 2),
          bottomLeft: const Radius.circular(14),
          bottomRight: const Radius.circular(14),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('KOD', style: MC.label(14, color: MC.asphalt)),
          FittedBox(child: Text(code, style: MC.display(52, color: MC.asphalt, spacing: 0))),
        ],
      ),
    );
  }
}

void showInfo(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Tek satırlık yazı isteyen pencere (konvoy kodu, durak adı...).
/// Yazı kutusunun denetleyicisi pencereyle birlikte yaşar ve kapanınca temizlenir.
Future<String?> askText(
  BuildContext context, {
  required String title,
  required String confirm,
  String? label,
  String? hint,
  TextStyle? style,
  bool code = false,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => _TextPrompt(
      title: title,
      confirm: confirm,
      label: label,
      hint: hint,
      style: style,
      code: code,
    ),
  );
}

class _TextPrompt extends StatefulWidget {
  const _TextPrompt({
    required this.title,
    required this.confirm,
    this.label,
    this.hint,
    this.style,
    this.code = false,
  });

  final String title;
  final String confirm;
  final String? label;
  final String? hint;
  final TextStyle? style;
  final bool code;

  @override
  State<_TextPrompt> createState() => _TextPromptState();
}

class _TextPromptState extends State<_TextPrompt> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _done() => Navigator.of(context).pop(_controller.text.trim());

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: MC.card,
      title: Text(widget.title, style: MC.display(26)),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        keyboardType: widget.code ? TextInputType.number : null,
        inputFormatters: widget.code
            ? [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)]
            : null,
        style: widget.style ?? MC.body(18),
        decoration: InputDecoration(
          labelText: widget.label,
          labelStyle: MC.body(15, color: MC.grey),
          hintText: widget.hint,
        ),
        onSubmitted: (_) => _done(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('VAZGEÇ', style: MC.display(18, color: MC.grey)),
        ),
        TextButton(
          onPressed: _done,
          child: Text(widget.confirm, style: MC.display(18, color: MC.yellow)),
        ),
      ],
    );
  }
}

/// Evet/hayır sorusu.
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String yes,
  String no = 'VAZGEÇ',
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: MC.card,
      title: Text(title, style: MC.display(24)),
      content: Text(message, style: MC.body(15)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(no, style: MC.display(18, color: MC.grey)),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(yes, style: MC.display(18, color: MC.red)),
        ),
      ],
    ),
  );
  return ok == true;
}

/// Turuncu uyarı kutusu (izin verilmedi, bağlantı yok gibi).
class WarningBox extends StatelessWidget {
  const WarningBox({super.key, required this.text, this.action, this.onAction});

  final String text;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      decoration: BoxDecoration(
        color: const Color(0xFF2E2414),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: MC.orange.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded, color: MC.orange, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: MC.body(13, color: MC.white))),
          if (action != null)
            TextButton(
              onPressed: onAction,
              child: Text(action!, style: MC.display(15, color: MC.orange)),
            ),
        ],
      ),
    );
  }
}
