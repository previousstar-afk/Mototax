import 'package:flutter/material.dart';

import '../core/profile.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/logo.dart';
import 'home_screen.dart';

/// Ad ve telefon. Konvoydakiler seni bu adla görür; acil durumda numaran ekibe gider.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, this.first = false});

  final bool first;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final _name = TextEditingController(text: Profile.me.name);
  late final _phone = TextEditingController(text: Profile.me.phone);
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.length < 2) {
      setState(() => _error = 'Adını yaz (en az 2 harf).');
      return;
    }
    await Profile.save(name: name, phone: _phone.text);
    if (!mounted) return;
    if (widget.first) {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const HomeScreen()));
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    InputDecoration deco(String label, String hint) => InputDecoration(
          labelText: label,
          hintText: hint,
          labelStyle: MC.body(15, color: MC.grey),
          filled: true,
          fillColor: MC.card,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
        );

    return Scaffold(
      body: SafeArea(
        child: FillScroll(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.first)
                const Row(children: [MotoLogo(size: 36), SizedBox(width: 10), MotoWordmark()])
              else
                const BackHeader(title: 'PROFİL'),
              const SizedBox(height: 40),
              Text(widget.first ? 'SEN\nKİMSİN?' : 'PROFİLİN', style: MC.display(64, height: 0.92)),
              const SizedBox(height: 12),
              Text(
                'Konvoydakiler seni bu adla görür. Telefonun sadece acil durumda ekibe gider.',
                style: MC.body(14, color: MC.grey),
              ),
              const SizedBox(height: 28),
              TextField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                style: MC.body(20, weight: FontWeight.w600),
                decoration: deco('Adın', 'Örn. Ahmet'),
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                style: MC.body(20, weight: FontWeight.w600),
                decoration: deco('Telefonun (isteğe bağlı)', '05xx xxx xx xx'),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: MC.body(14, color: MC.orange)),
              ],
              const Spacer(),
              const SizedBox(height: 24),
              BigButton(label: 'KAYDET', center: true, onTap: _save),
            ],
          ),
        ),
      ),
    );
  }
}
