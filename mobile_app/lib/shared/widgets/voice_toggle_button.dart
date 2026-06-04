import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile_app/core/cubits/voice_cubit.dart';

/// AppBar icon toggle
class VoiceToggleButton extends StatelessWidget {
  const VoiceToggleButton({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<VoiceCubit, VoiceState>(
      builder: (context, state) {
        return Tooltip(
          message: state.isEnabled ? 'إيقاف الصوت' : 'تشغيل الصوت',
          child: IconButton(
            icon: Icon(
              state.isEnabled ? Icons.volume_up : Icons.volume_off,
              color: state.isEnabled ? Colors.white : Colors.white38,
            ),
            onPressed: () => context.read<VoiceCubit>().toggle(),
          ),
        );
      },
    );
  }
}

/// Floating kill-switch button — place as Scaffold.floatingActionButton
class VoiceKillSwitchFAB extends StatelessWidget {
  final String heroTag;
  const VoiceKillSwitchFAB({super.key, this.heroTag = 'voice_kill_switch'});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<VoiceCubit, VoiceState>(
      builder: (context, state) {
        final isOn = state.isEnabled;
        return FloatingActionButton.small(
          heroTag: heroTag,
          backgroundColor:
              isOn ? Colors.teal.withValues(alpha: 0.85) : Colors.grey.shade600,
          tooltip: isOn ? 'إيقاف الصوت' : 'تشغيل الصوت',
          onPressed: () => context.read<VoiceCubit>().toggle(),
          child: Icon(
            isOn ? Icons.volume_up : Icons.volume_off,
            color: Colors.white,
            size: 20,
          ),
        );
      },
    );
  }
}

/// Settings card toggle
class VoiceToggleCard extends StatelessWidget {
  const VoiceToggleCard({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<VoiceCubit, VoiceState>(
      builder: (context, state) {
        final cs = Theme.of(context).colorScheme;
        return Card(
          child: SwitchListTile(
            secondary: Icon(
              state.isEnabled ? Icons.volume_up : Icons.volume_off,
              color: state.isEnabled ? cs.primary : Colors.grey,
            ),
            title: const Text('المساعد الصوتي',
                style: TextStyle(fontFamily: 'Arial')),
            subtitle: Text(
              state.isEnabled ? 'مفعّل' : 'معطّل',
              style: const TextStyle(fontFamily: 'Arial', fontSize: 12),
            ),
            value: state.isEnabled,
            onChanged: (_) => context.read<VoiceCubit>().toggle(),
          ),
        );
      },
    );
  }
}
