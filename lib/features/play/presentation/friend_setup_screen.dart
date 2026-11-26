import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/nav.dart';
import '../../../core/widgets/glass.dart';
import '../../profile/application/profile_controller.dart';
import '../../settings/application/settings_controller.dart';
import '../application/friend_game_controller.dart';
import '../domain/time_control.dart';
import 'friend_game_screen.dart';

class FriendSetupScreen extends ConsumerStatefulWidget {
  const FriendSetupScreen({super.key});

  @override
  ConsumerState<FriendSetupScreen> createState() => _FriendSetupScreenState();
}

class _FriendSetupScreenState extends ConsumerState<FriendSetupScreen> {
  late final _white = TextEditingController(text: ref.read(profileProvider).name);
  final _black = TextEditingController(text: 'Friend');
  String _category = 'Rapid';
  TimeControl _control = TimeControl.presets[3];
  double _customMin = 10;
  double _customInc = 5;
  PnpLayout _layout = PnpLayout.rotate;
  late bool _handoff = ref.read(settingsProvider).pnpHandoffScreen;

  static const _categories = ['Blitz', 'Rapid', 'Classical', 'Custom', 'No clock'];

  @override
  void dispose() {
    _white.dispose();
    _black.dispose();
    super.dispose();
  }

  TimeControl get _effective => switch (_category) {
        'Custom' => TimeControl('Custom', 'Custom', Duration(minutes: _customMin.round()), Duration(seconds: _customInc.round())),
        'No clock' => TimeControl.unlimitedControl,
        _ => _control,
      };

  void _start() {
    replacePage(
      context,
      FriendGameScreen(
        whiteName: _white.text.trim().isEmpty ? 'White' : _white.text.trim(),
        blackName: _black.text.trim().isEmpty ? 'Black' : _black.text.trim(),
        timeControl: _effective,
        layout: _layout,
        handoff: _handoff,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final presets = TimeControl.presets.where((p) => p.category == _category).toList();
    return AppScaffold(
      title: 'Play with a Friend',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          GlassCard(
            child: Row(
              children: [
                const IconBadge(icon: Icons.phone_iphone_rounded, gradient: AppColors.warmGradient),
                const SizedBox(width: 12),
                Expanded(
                  child: Text('Pass & Play: two players, one phone. White moves, then hands the phone to Black.',
                      style: t.bodyMedium),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _nameField(_white, 'White', Icons.circle_outlined)),
              const SizedBox(width: 10),
              Expanded(child: _nameField(_black, 'Black', Icons.circle)),
            ],
          ),
          const SizedBox(height: 20),
          Text('Time control', style: t.titleMedium),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in _categories)
                ChoiceChip(
                  label: Text(c),
                  selected: _category == c,
                  onSelected: (_) => setState(() {
                    _category = c;
                    final p = TimeControl.presets.where((x) => x.category == c);
                    if (p.isNotEmpty) _control = p.first;
                  }),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (presets.isNotEmpty)
            Row(
              children: [
                for (final p in presets)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: GlassCard(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        onTap: () => setState(() => _control = p),
                        borderColor: _control == p ? AppColors.primary : null,
                        child: Column(
                          children: [
                            Text(p.label, style: t.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                            Text('min + sec', style: t.labelSmall),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          if (_category == 'Custom')
            GlassCard(
              child: Column(
                children: [
                  Row(children: [
                    const Text('Minutes'),
                    Expanded(
                      child: Slider(
                        value: _customMin,
                        min: 1,
                        max: 120,
                        divisions: 119,
                        label: '${_customMin.round()}',
                        onChanged: (v) => setState(() => _customMin = v),
                      ),
                    ),
                    SizedBox(width: 36, child: Text('${_customMin.round()}', textAlign: TextAlign.end)),
                  ]),
                  Row(children: [
                    const Text('Increment'),
                    Expanded(
                      child: Slider(
                        value: _customInc,
                        min: 0,
                        max: 60,
                        divisions: 60,
                        label: '${_customInc.round()}s',
                        onChanged: (v) => setState(() => _customInc = v),
                      ),
                    ),
                    SizedBox(width: 36, child: Text('${_customInc.round()}s', textAlign: TextAlign.end)),
                  ]),
                ],
              ),
            ),
          const SizedBox(height: 20),
          Text('Board layout', style: t.titleMedium),
          const SizedBox(height: 10),
          for (final l in PnpLayout.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: GlassCard(
                padding: const EdgeInsets.all(14),
                onTap: () => setState(() => _layout = l),
                borderColor: _layout == l ? AppColors.primary : null,
                child: Row(
                  children: [
                    Icon(switch (l) {
                      PnpLayout.rotate => Icons.screen_rotation_rounded,
                      PnpLayout.faceToFace => Icons.table_restaurant_rounded,
                      PnpLayout.fixed => Icons.crop_portrait_rounded,
                    }),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [Text(l.label, style: t.titleSmall), Text(l.description, style: t.bodySmall)],
                      ),
                    ),
                    if (_layout == l) const Icon(Icons.check_circle_rounded, color: AppColors.primary),
                  ],
                ),
              ),
            ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _handoff,
            onChanged: (v) => setState(() => _handoff = v),
            title: const Text('"Pass the phone" screen'),
            subtitle: const Text('Pause between turns so nobody plays by accident'),
          ),
          const SizedBox(height: 16),
          GradientButton(label: 'Start game', icon: Icons.play_arrow_rounded, onPressed: _start, gradient: AppColors.warmGradient),
        ],
      ),
    );
  }

  Widget _nameField(TextEditingController c, String label, IconData icon) => TextField(
        controller: c,
        textCapitalization: TextCapitalization.words,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
        ),
      );
}
