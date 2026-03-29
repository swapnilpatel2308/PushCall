import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../services/fake_call_session.dart';

class IncomingCallScreen extends StatefulWidget {
  const IncomingCallScreen({
    Key? key,
    required this.callerName,
    required this.message,
  }) : super(key: key);

  final String callerName;
  final String message;

  @override
  State<IncomingCallScreen> createState() => _IncomingCallScreenState();
}

class _IncomingCallScreenState extends State<IncomingCallScreen> {
  final FakeCallSession _session = FakeCallSession();
  final FlutterTts _tts = FlutterTts();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _session.start();
    });
  }

  @override
  void dispose() {
    _session.stop();
    super.dispose();
  }

  Future<void> _accept() async {
    await _session.stop();
    if (mounted) Navigator.of(context).pop();
    final text = widget.message.trim().isEmpty
        ? 'You have no new message.'
        : widget.message;
    await _tts.setLanguage('en-US');
    await _tts.speak(text);
  }

  Future<void> _reject() async {
    await _session.stop();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black87,
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 48),
            const Icon(Icons.phone_in_talk, size: 72, color: Colors.white70),
            const SizedBox(height: 24),
            Text(
              'Incoming call',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(color: Colors.white54),
            ),
            const SizedBox(height: 12),
            Text(
              widget.callerName,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const Spacer(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _CallButton(
                  label: 'Decline',
                  color: Colors.redAccent,
                  icon: Icons.call_end,
                  onPressed: _reject,
                ),
                _CallButton(
                  label: 'Accept',
                  color: Colors.green,
                  icon: Icons.call,
                  onPressed: _accept,
                ),
              ],
            ),
            const SizedBox(height: 48),
          ],
        ),
      ),
    );
  }
}

class _CallButton extends StatelessWidget {
  const _CallButton({
    Key? key,
    required this.label,
    required this.color,
    required this.icon,
    required this.onPressed,
  }) : super(key: key);

  final String label;
  final Color color;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Material(
          color: color,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Icon(icon, color: Colors.white, size: 32),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(color: Colors.white70)),
      ],
    );
  }
}
