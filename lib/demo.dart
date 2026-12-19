import 'package:flutter/material.dart';

import 'theme.dart';

/// 1. adım için örnek veriler. Gerçek kullanıcılar ve konvoylar 2. adımda gelecek.
/// Bu telefonu kullanan kişi örnekte Ahmet (konvoyun lideri).
class Rider {
  const Rider(this.name, this.device, this.bg, this.fg);

  final String name;
  final String device;
  final Color bg;
  final Color fg;

  String get letter => name.substring(0, 1);
}

class Demo {
  Demo._();

  static const convoyName = 'EGE TURU';
  static const convoyCode = 'K7·42';

  static const ahmet = Rider('Ahmet', 'Sena 50S', MC.white, MC.asphalt);
  static const filiz = Rider('Filiz', 'Cardo Packtalk', MC.yellow, MC.asphalt);
  static const mert = Rider('Mert', 'Sena 20S', MC.line, MC.white);

  /// Bu telefonun sahibi.
  static const me = ahmet;
}
