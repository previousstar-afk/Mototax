import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../core/convoy.dart';
import '../core/profile.dart';
import '../core/routing.dart';
import '../theme.dart';
import 'common.dart';

const _distance = Distance();

/// Üyenin bana göre konumu: "350 m geride", "1,2 km önde" ya da sadece uzaklık.
String relativeText(Member m) {
  final c = Convoy.i;
  final me = c.myPos;
  if (m.id == Profile.me.id) return 'sen';
  if (m.pos == null) return 'konum bekleniyor';
  if (me == null) return 'konumun kapalı';
  final r = c.route;
  if (r != null) {
    final a = project(r, me);
    final b = project(r, m.pos!);
    if (a.offset < 300 && b.offset < 300) {
      final diff = b.along - a.along;
      if (diff.abs() < 40) return 'yanında';
      return diff > 0 ? '${shortDistance(diff)} önde' : '${shortDistance(-diff)} geride';
    }
  }
  final d = _distance.as(LengthUnit.Meter, me, m.pos!);
  return d < 40 ? 'yanında' : '${shortDistance(d)} uzakta';
}

/// Lobideki canlı üye listesi.
class MemberList extends StatelessWidget {
  const MemberList({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Convoy.i,
      builder: (context, _) {
        final c = Convoy.i;
        final list = c.ordered;
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Padding(
                padding: EdgeInsets.only(left: 17),
                child: DashedLane(dash: 22, gap: 12),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  children: [
                    for (final m in list) ...[
                      MemberRow(member: m),
                      const SizedBox(height: 10),
                    ],
                    if (list.length < 2)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: MC.line, width: 2),
                        ),
                        child: Text(
                          'Henüz kimse katılmadı. Kodu arkadaşlarına gönder.',
                          style: MC.body(14, color: MC.grey),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class MemberRow extends StatelessWidget {
  const MemberRow({super.key, required this.member, this.compact = false});

  final Member member;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = Convoy.i;
    final isMe = member.id == Profile.me.id;
    final isLeader = member.id == c.leaderId;
    final speaking = c.isSpeaking(member.id);
    final state = c.voiceState(member.id);
    final connected = isMe || state == 'bağlı';

    final sub = <String>[
      if (isLeader) 'lider',
      if (isMe) 'sen' else relativeText(member),
    ].join(' · ');

    String status;
    Color statusColor;
    if (isMe) {
      status = c.muted ? 'SESSİZ' : 'AÇIK';
      statusColor = c.muted ? MC.orange : MC.green;
    } else if (speaking) {
      status = 'KONUŞUYOR';
      statusColor = MC.yellow;
    } else if (connected) {
      status = 'BAĞLI';
      statusColor = MC.green;
    } else {
      status = trUpper(state);
      statusColor = state == 'bağlanamadı' ? MC.red : MC.orange;
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: EdgeInsets.symmetric(horizontal: 14, vertical: compact ? 10 : 14),
      decoration: BoxDecoration(
        color: speaking ? MC.yellow : MC.card,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Avatar(
            member.letter,
            size: 40,
            bg: speaking ? MC.asphalt : (isLeader ? MC.white : MC.line),
            fg: speaking ? MC.yellow : (isLeader ? MC.asphalt : MC.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  member.name,
                  overflow: TextOverflow.ellipsis,
                  style: MC.body(17,
                      weight: FontWeight.w600, color: speaking ? MC.asphalt : MC.white),
                ),
                Text(
                  sub,
                  overflow: TextOverflow.ellipsis,
                  style: MC.body(13, color: speaking ? MC.asphalt : MC.grey),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(status,
              style: MC.label(13, color: speaking ? MC.asphalt : statusColor, spacing: 1)),
        ],
      ),
    );
  }
}
