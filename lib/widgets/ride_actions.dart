import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/convoy.dart';
import '../theme.dart';

/// Sürüş ekranlarının altındaki büyük butonlar: SUSTUR · MOLA · ACİL.
class RideActions extends StatelessWidget {
  const RideActions({super.key, this.height = 96});

  final double height;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Convoy.i,
      builder: (context, _) {
        final muted = Convoy.i.muted;
        return Row(
          children: [
            Expanded(
              flex: 13,
              child: _ActionTile(
                icon: muted ? Icons.mic_rounded : Icons.mic_off_rounded,
                label: muted ? 'SESİ AÇ' : 'SUSTUR',
                bg: muted ? MC.yellow : MC.white,
                fg: MC.asphalt,
                height: height,
                onTap: Convoy.i.toggleMute,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 10,
              child: _ActionTile(
                icon: Icons.coffee_rounded,
                label: 'MOLA',
                bg: MC.card,
                fg: MC.yellow,
                height: height,
                onTap: () => Convoy.i.sendAlert('mola'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 10,
              child: HoldToTrigger(
                height: height,
                onTriggered: () => Convoy.i.sendAlert('acil'),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.bg,
    required this.fg,
    required this.height,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color bg;
  final Color fg;
  final double height;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          HapticFeedback.mediumImpact();
          onTap();
        },
        child: SizedBox(
          height: height,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: fg, size: 28),
              const SizedBox(height: 4),
              FittedBox(child: Text(label, style: MC.display(20, color: fg))),
            ],
          ),
        ),
      ),
    );
  }
}

/// Yanlışlıkla basılmasın diye 2 saniye basılı tutunca çalışan acil butonu.
class HoldToTrigger extends StatefulWidget {
  const HoldToTrigger({super.key, required this.onTriggered, this.height = 96});

  final VoidCallback onTriggered;
  final double height;

  @override
  State<HoldToTrigger> createState() => _HoldToTriggerState();
}

class _HoldToTriggerState extends State<HoldToTrigger> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  )..addStatusListener(_onStatus);

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      HapticFeedback.heavyImpact();
      _c.value = 0;
      widget.onTriggered();
    }
  }

  void _start() {
    HapticFeedback.selectionClick();
    _c.forward();
  }

  void _cancel() {
    if (_c.isAnimating || _c.value > 0) _c.reverse();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Acil durum. Göndermek için iki saniye basılı tut.',
      onLongPress: widget.onTriggered,
      child: GestureDetector(
        onTapDown: (_) => _start(),
        onTapUp: (_) => _cancel(),
        onTapCancel: _cancel,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: SizedBox(
            height: widget.height,
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, _) => Stack(
                fit: StackFit.expand,
                children: [
                  const ColoredBox(color: MC.red),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: FractionallySizedBox(
                      heightFactor: _c.value,
                      widthFactor: 1,
                      child: const ColoredBox(color: MC.redDark),
                    ),
                  ),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.warning_amber_rounded, color: Colors.white, size: 28),
                      const SizedBox(height: 2),
                      FittedBox(child: Text('ACİL', style: MC.display(20, color: Colors.white))),
                      Text(
                        _c.value > 0 ? 'bırakma…' : '2 sn bas',
                        style: MC.body(11, color: MC.redSoft, weight: FontWeight.w500),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Acil durum ekranı kapandıktan sonra sürüş ekranlarının üstünde kalan kırmızı şerit.
class EmergencyBanner extends StatelessWidget {
  const EmergencyBanner({super.key, this.onOpen});

  final void Function(ConvoyAlert alert)? onOpen;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Convoy.i,
      builder: (context, _) {
        final a = Convoy.i.emergency;
        if (a == null) return const SizedBox.shrink();
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(color: MC.red, borderRadius: BorderRadius.circular(16)),
          child: Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: onOpen == null ? null : () => onOpen!(a),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
                    child: Row(
                      children: [
                        const Icon(Icons.warning_amber_rounded, color: Colors.white, size: 22),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'ACİL · ${a.name} yardım istiyor',
                            style: MC.display(18, color: Colors.white),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Şeridi kapat',
                onPressed: Convoy.i.clearEmergencyBanner,
                icon: const Icon(Icons.close_rounded, color: Colors.white),
              ),
            ],
          ),
        );
      },
    );
  }
}
