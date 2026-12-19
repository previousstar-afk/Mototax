import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/convoy.dart';
import '../core/profile.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/members.dart';
import 'ride_screen.dart';
import 'route_plan_screen.dart';

/// Konvoy lobisi: kod, davet, canlı üye listesi. Lider "yola çık" deyince herkes sürüşe geçer.
class LobbyScreen extends StatefulWidget {
  const LobbyScreen({super.key});

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen> {
  bool _moved = false;

  @override
  void initState() {
    super.initState();
    Convoy.i.addListener(_watch);
  }

  @override
  void dispose() {
    Convoy.i.removeListener(_watch);
    super.dispose();
  }

  void _watch() {
    final c = Convoy.i;
    if (!mounted || _moved) return;
    if (!c.active) {
      _moved = true;
      Navigator.of(context).popUntil((r) => r.isFirst);
    } else if (c.started) {
      _moved = true;
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const RideScreen()));
    }
  }

  String get _inviteText {
    final c = Convoy.i;
    return 'MotoCall konvoyuma katıl!\n'
        'Konvoy: ${c.name}\n'
        'Kod: ${prettyCode(c.code ?? '')}\n'
        'Uygulamada "Konvoya katıl"a bas ve kodu yaz.';
  }

  Future<void> _invite() async {
    await Clipboard.setData(ClipboardData(text: _inviteText));
    final uri = Uri.parse('https://wa.me/?text=${Uri.encodeComponent(_inviteText)}');
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication).catchError((_) => false);
    if (!ok && mounted) showInfo(context, 'Davet kopyalandı, istediğin yere yapıştır.');
  }

  Future<void> _leave() async {
    final ok = await confirm(context,
        title: 'KONVOYDAN AYRIL?', message: 'Konvoydan çıkacaksın.', yes: 'AYRIL');
    if (ok) await Convoy.i.leave();
  }

  Future<void> _rename() async {
    final n = await askText(context, title: 'KONVOYUN ADI', confirm: 'KAYDET', hint: Convoy.i.name);
    if (n != null && n.isNotEmpty) await Convoy.i.rename(n);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).popUntil((r) => r.isFirst);
      },
      child: Scaffold(
        body: SafeArea(
          child: ListenableBuilder(
            listenable: Convoy.i,
            builder: (context, _) {
              final c = Convoy.i;
              return FillScroll(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        RoundIcon(
                          icon: Icons.arrow_back_rounded,
                          label: 'Ana ekran',
                          onTap: () => Navigator.of(context).popUntil((r) => r.isFirst),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(c.amLeader ? 'KONVOYUN · LİDER SENSİN' : 'KONVOY',
                              style: MC.label(15)),
                        ),
                        TextButton(
                          onPressed: _leave,
                          child: Text('AYRIL', style: MC.display(16, color: MC.red)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    GestureDetector(
                      onTap: c.amLeader ? _rename : null,
                      child: Text(trUpper(c.name), style: MC.display(48, height: 0.95)),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        KmStone(code: prettyCode(c.code ?? '')),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text('Arkadaşların uygulamada bu kodu yazarak katılır.',
                                  style: MC.body(14, color: MC.grey)),
                              const SizedBox(height: 10),
                              BigButton(
                                label: 'DAVET ET',
                                bg: MC.card,
                                fg: MC.white,
                                height: 52,
                                fontSize: 18,
                                center: true,
                                onTap: _invite,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    Row(
                      children: [
                        Text('KONVOY SIRASI', style: MC.label(15)),
                        const Spacer(),
                        Text('${c.members.length} kişi', style: MC.body(13, color: MC.grey)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const MemberList(),
                    if (c.voiceError != null || c.locationError != null) ...[
                      const SizedBox(height: 12),
                      WarningBox(text: c.voiceError ?? c.locationError!),
                    ],
                    const SizedBox(height: 18),
                    BigButton(
                      label: c.amLeader
                          ? (c.stops.length >= 2 ? 'ROTAYI DÜZENLE' : 'ROTA BELİRLE')
                          : (c.stops.length >= 2 ? 'ROTAYI GÖR' : 'ROTA BEKLENİYOR'),
                      outline: true,
                      fg: MC.white,
                      height: 60,
                      fontSize: 22,
                      trailing: Text(
                        c.stops.length >= 2 ? '${c.stops.last.name}' : '',
                        style: MC.body(13, color: MC.grey),
                        overflow: TextOverflow.ellipsis,
                      ),
                      onTap: () => Navigator.of(context)
                          .push(MaterialPageRoute(builder: (_) => const RoutePlanScreen())),
                    ),
                    const Spacer(),
                    const SizedBox(height: 20),
                    if (c.amLeader)
                      BigButton(
                        label: 'YOLA ÇIK',
                        trailing:
                            const Icon(Icons.arrow_forward_rounded, color: MC.asphalt, size: 30),
                        onTap: () => c.start(),
                      )
                    else ...[
                      Text('Lider yola çıkınca sürüş ekranı kendiliğinden açılır.',
                          textAlign: TextAlign.center, style: MC.body(13, color: MC.grey)),
                      const SizedBox(height: 10),
                      BigButton(
                        label: 'SÜRÜŞ EKRANINA GEÇ',
                        outline: true,
                        fg: MC.yellow,
                        center: true,
                        fontSize: 24,
                        onTap: () {
                          _moved = true;
                          Navigator.of(context).pushReplacement(
                              MaterialPageRoute(builder: (_) => const RideScreen()));
                        },
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
