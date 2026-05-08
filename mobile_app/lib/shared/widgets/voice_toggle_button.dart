import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mobile_app/core/providers/voice_provider.dart';

/// AppBar icon toggle
class VoiceToggleButton extends StatelessWidget {
  const VoiceToggleButton({super.key});

  @override
  Widget build(BuildContext context) {
    final voice = context.watch<VoiceProvider>();
    return Tooltip(
      message: voice.isEnabled ? 'إيقاف الصوت' : 'تشغيل الصوت',
      child: IconButton(
        icon: Icon(
          voice.isEnabled ? Icons.volume_up : Icons.volume_off,
          color: voice.isEnabled ? Colors.white : Colors.white38,
        ),
        onPressed: () => context.read<VoiceProvider>().toggle(),
      ),
    );
  }
}

/// Floating kill-switch button — place as Scaffold.floatingActionButton
class VoiceKillSwitchFAB extends StatelessWidget {
  final String heroTag;
  const VoiceKillSwitchFAB({super.key, this.heroTag = 'voice_kill_switch'});

  @override
  Widget build(BuildContext context) {
    final voice = context.watch<VoiceProvider>();
    final isOn  = voice.isEnabled;

    return FloatingActionButton.small(
      heroTag: heroTag,
      backgroundColor: isOn ? Colors.teal.withValues(alpha: 0.85) : Colors.grey.shade600,
      tooltip: isOn ? 'إيقاف الصوت' : 'تشغيل الصوت',
      onPressed: () => context.read<VoiceProvider>().toggle(),
      child: Icon(
        isOn ? Icons.volume_up : Icons.volume_off,
        color: Colors.white,
        size: 20,
      ),
    );
  }
}

/// Settings card toggle
class VoiceToggleCard extends StatelessWidget {
  const VoiceToggleCard({super.key});

  @override
  Widget build(BuildContext context) {
    final voice = context.watch<VoiceProvider>();
    final cs    = Theme.of(context).colorScheme;
    return Card(
      child: SwitchListTile(
        secondary: Icon(
          voice.isEnabled ? Icons.volume_up : Icons.volume_off,
          color: voice.isEnabled ? cs.primary : Colors.grey,
        ),
        title: const Text('المساعد الصوتي',
            style: TextStyle(fontFamily: 'Arial')),
        subtitle: Text(
          voice.isEnabled ? 'مفعّل' : 'معطّل',
          style: const TextStyle(fontFamily: 'Arial', fontSize: 12),
        ),
        value: voice.isEnabled,
        onChanged: (_) => context.read<VoiceProvider>().toggle(),
      ),
    );
  }
}
