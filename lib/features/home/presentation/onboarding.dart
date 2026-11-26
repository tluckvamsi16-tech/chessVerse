import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/glass.dart';
import '../../profile/application/profile_controller.dart';

Future<void> showOnboarding(BuildContext context, WidgetRef ref) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    isDismissible: false,
    enableDrag: false,
    builder: (_) => const _OnboardingSheet(),
  );
}

class _OnboardingSheet extends ConsumerStatefulWidget {
  const _OnboardingSheet();

  @override
  ConsumerState<_OnboardingSheet> createState() => _OnboardingSheetState();
}

class _OnboardingSheetState extends ConsumerState<_OnboardingSheet> {
  final _name = TextEditingController();
  int _level = 0;

  static const _levels = [
    ('New to chess', 'Start from the rules', Icons.child_care_rounded),
    ('I know the rules', 'Unlock the Intermediate path', Icons.trending_up_rounded),
    ('Club player', 'Unlock every path', Icons.emoji_events_rounded),
  ];

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _finish() {
    final c = ref.read(profileProvider.notifier);
    c.setName(_name.text);
    if (_level >= 1) c.unlockPath('intermediate');
    if (_level >= 2) c.unlockPath('advanced');
    c.setOnboarded();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 4, 22, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ShaderMask(
              shaderCallback: (r) => AppColors.brandGradient.createShader(r),
              child: Text('Welcome to ChessVerse', style: t.headlineMedium?.copyWith(color: Colors.white)),
            ),
            const SizedBox(height: 6),
            Text('Play, understand and master chess — completely offline and free.', style: t.bodyMedium),
            const SizedBox(height: 22),
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: 'Your name',
                prefixIcon: const Icon(Icons.person_rounded),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
            const SizedBox(height: 20),
            Text('How well do you know chess?', style: t.titleMedium),
            const SizedBox(height: 10),
            for (var i = 0; i < _levels.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: GlassCard(
                  onTap: () => setState(() => _level = i),
                  borderColor: _level == i ? AppColors.primary : null,
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      IconBadge(icon: _levels[i].$3, size: 40, gradient: AppColors.gradientFor(i)),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_levels[i].$1, style: t.titleMedium),
                            Text(_levels[i].$2, style: t.bodySmall),
                          ],
                        ),
                      ),
                      Icon(_level == i ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                          color: _level == i ? AppColors.primary : null),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 10),
            GradientButton(label: "Let's play", icon: Icons.arrow_forward_rounded, onPressed: _finish),
          ],
        ),
      ),
    );
  }
}
