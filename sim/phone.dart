// Bir "telefon": uygulamanın gerçek konvoy ve ses koduyla çalışır.
// sim/run.sh bundan 5 tane açar.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:motocall/core/convoy.dart';
import 'package:motocall/core/profile.dart';
import 'package:motocall/core/voice.dart';

final _env = Platform.environment;
final _index = int.parse(_env['PHONE']!);
final _count = int.parse(_env['PHONES']!);
final _dir = _env['SIMDIR']!;
const _names = ['Ahmet', 'Filiz', 'Mert', 'Zeynep', 'Can'];

Future<String> _waitFile(String name, int seconds) async {
  final f = File('$_dir/$name');
  for (var i = 0; i < seconds * 5; i++) {
    if (f.existsSync()) return f.readAsStringSync();
    await Future.delayed(const Duration(milliseconds: 200));
  }
  throw TimeoutException('$name bekleniyordu');
}

Future<bool> _until(bool Function() ok, int seconds) async {
  for (var i = 0; i < seconds * 5; i++) {
    if (ok()) return true;
    await Future.delayed(const Duration(milliseconds: 200));
  }
  return false;
}

void _write(String name, String text) {
  File('$_dir/$name.tmp').writeAsStringSync(text);
  File('$_dir/$name.tmp').renameSync('$_dir/$name');
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SizedBox.shrink());
  final out = <String, dynamic>{'telefon': _names[_index]};
  final c = Convoy.i;
  final sw = Stopwatch();
  final olaylar = <String>[];
  out['olaylar'] = olaylar;
  VoiceMesh.trace = (s) => olaylar.add('${sw.elapsedMilliseconds} $s');
  try {
    await Profile.load();
    await Profile.save(name: _names[_index], phone: '');
    final alerts = <String>[];
    c.alerts.listen((a) => alerts.add('${a.kind}:${a.name}'));

    if (_index == 0) {
      await c.create('Test Turu');
      _write('code', c.code!);
      sw.start();
    } else {
      final code = await _waitFile('code', 60);
      sw.start();
      await c.find(prettyCode(code).toLowerCase());
      out['kodla_buldu_ms'] = sw.elapsedMilliseconds;
      out['konvoy'] = c.name;
      await c.join();
    }

    out['herkesi_gordu'] = await _until(() => c.members.length == _count, 60);
    bool allConnected() =>
        c.others.length == _count - 1 && c.others.every((m) => c.voiceState(m.id) == 'bağlı');
    out['ses_baglandi'] = await _until(allConnected, 90);
    out['ses_baglanma_ms'] = sw.elapsedMilliseconds;
    out['ses_hatasi'] = c.voiceError;
    out['durumlar'] = {for (final m in c.others) m.name: c.voiceState(m.id)};
    c.toggleMute(); // herkes sustu
    _write('ready$_index', 'ok');
    for (var i = 0; i < _count; i++) {
      await _waitFile('ready$i', 120);
    }
    if (_index == 0) _write('t0', '${DateTime.now().millisecondsSinceEpoch + 4000}');
    final t0 = int.parse(await _waitFile('t0', 60));

    // Sırayla herkes 8 saniye konuşur; diğerleri kimi duyduğunu ölçer.
    final heard = <String, Map<String, double>>{};
    for (var turn = 0; turn < _count; turn++) {
      final start = t0 + turn * 10000;
      await Future.delayed(
          Duration(milliseconds: start - DateTime.now().millisecondsSinceEpoch));
      if (turn == _index) c.toggleMute();
      await Future.delayed(const Duration(milliseconds: 1500));
      final peak = <String, double>{};
      final end = start + 7500;
      while (DateTime.now().millisecondsSinceEpoch < end) {
        for (final m in c.others) {
          final l = c.voice?.levels.value[m.id] ?? 0;
          if (l > (peak[m.name] ?? 0)) peak[m.name] = l;
        }
        await Future.delayed(const Duration(milliseconds: 200));
      }
      if (turn == _index) c.toggleMute();
      if (turn != _index) heard[_names[turn]] = peak;
    }
    out['duydu'] = heard;
    out['dogru_kisiyi_duydu'] = heard.entries.every((e) =>
        (e.value[e.key] ?? 0) > 0.04 &&
        e.value.entries.every((x) => x.key == e.key || x.value < 0.04));

    // Filiz mola ister, Ahmet yola çıkar.
    await Future.delayed(const Duration(seconds: 2));
    if (_index == 1) await c.sendAlert('mola');
    if (_index == 0) await c.start();
    out['mola_uyarisi'] = await _until(() => alerts.contains('mola:Filiz'), 15);
    out['yola_cikti'] = await _until(() => c.started, 15);
    _write('end$_index', 'ok');
    for (var i = 0; i < _count; i++) {
      await _waitFile('end$i', 60);
    }

    // Son kişi ayrılır; diğerlerinin listesinden düşmeli.
    if (_index == _count - 1) {
      await c.leave();
      out['ayrildi'] = true;
    } else {
      out['ayrilan_listeden_dustu'] = await _until(() => c.members.length == _count - 1, 20);
    }
  } catch (e, s) {
    out['HATA'] = '$e\n$s';
  }
  _write('sonuc$_index.json', const JsonEncoder.withIndent('  ').convert(out));
  exit(0);
}
