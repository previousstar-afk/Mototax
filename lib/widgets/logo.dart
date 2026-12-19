import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme.dart';

/// MotoCall logosu: telefonun içinde motor süren adam (küçük boyutlar için sade çizim).
class MotoLogo extends StatelessWidget {
  const MotoLogo({super.key, this.size = 36, this.inverted = false});

  final double size;
  final bool inverted;

  static const _svg = '<svg width="240" height="240" viewBox="0 0 240 240"><rect width="240" height="240" rx="54" fill="{BG}"/><path d="M180 22 Q212 34 220 66" stroke="{FG}" stroke-width="14" fill="none" stroke-linecap="round"/><rect x="46" y="22" width="136" height="198" rx="30" fill="{FG}"/><path d="M96 152 L108 128 L140 126 L148 140 L128 154 Z" fill="{BG}" stroke="{BG}" stroke-width="8" stroke-linejoin="round"/><g fill="none" stroke="{BG}" stroke-linecap="round" stroke-linejoin="round"><circle cx="82" cy="166" r="20" stroke-width="14"/><circle cx="150" cy="166" r="20" stroke-width="14"/><path d="M150 166 L140 122" stroke-width="12"/><path d="M106 128 L122 100" stroke="{FG}" stroke-width="28"/><path d="M106 128 L122 100" stroke-width="20"/><path d="M122 104 L142 118" stroke="{FG}" stroke-width="20"/><path d="M122 104 L142 118" stroke-width="12"/></g><circle cx="128" cy="78" r="19" fill="{BG}"/></svg>';

  static String _hex(Color c) =>
      '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

  @override
  Widget build(BuildContext context) {
    final bg = inverted ? MC.asphalt : MC.yellow;
    final fg = inverted ? MC.yellow : MC.asphalt;
    final svg = _svg.replaceAll('{BG}', _hex(bg)).replaceAll('{FG}', _hex(fg));
    return Semantics(
      label: 'MotoCall logosu',
      child: SvgPicture.string(svg, width: size, height: size),
    );
  }
}

/// "MOTO" beyaz, "CALL" sarı yazı.
class MotoWordmark extends StatelessWidget {
  const MotoWordmark({super.key, this.size = 26});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        style: MC.display(size),
        children: const [
          TextSpan(text: 'MOTO'),
          TextSpan(text: 'CALL', style: TextStyle(color: MC.yellow)),
        ],
      ),
    );
  }
}
