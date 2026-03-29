import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/firebase_messaging_service.dart';
import '../services/fake_call_router.dart';
import '../services/payload_history_service.dart';
import '../services/scheduled_call_service.dart';
import '../services/token_sender_service.dart';

enum _CallDelay { now, sec3, sec5 }

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  final _callerCtrl = TextEditingController(text: 'Alex');
  final _messageCtrl = TextEditingController(text: 'This is your scheduled reminder. Have a great day.');
  final _urlCtrl = TextEditingController();
  final _usernameCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _ackUrlCtrl = TextEditingController();
  final _ackUsernameCtrl = TextEditingController();
  final _ackPasswordCtrl = TextEditingController();
  _CallDelay _delay = _CallDelay.now;
  Timer? _foregroundTimer;
  bool _checkingPermissions = false, _sendingToken = false, _savingAckConfig = false;
  bool _notificationAllowed = false, _exactAlarmAllowed = false, _fullScreenIntentAllowed = false, _batteryUnrestricted = false;
  final Set<String> _acknowledgingIds = <String>{};
  String? _testStatus, _sendStatus, _ackConfigStatus;
  String? _historyStatus;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _loadConfig();
      await _ensurePermissions();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _foregroundTimer?.cancel();
    for (final c in [_callerCtrl, _messageCtrl, _urlCtrl, _usernameCtrl, _passwordCtrl, _ackUrlCtrl, _ackUsernameCtrl, _ackPasswordCtrl]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _foregroundTimer?.cancel();
      _foregroundTimer = null;
    }
    if (state == AppLifecycleState.resumed) _refreshPermissionStatus();
  }

  String get _caller => _callerCtrl.text.trim().isEmpty ? 'Unknown' : _callerCtrl.text.trim();
  String get _message => _messageCtrl.text;

  Future<void> _loadConfig() async {
    final tokenConfig = await TokenSenderService.loadConfig();
    _urlCtrl.text = tokenConfig.url;
    _usernameCtrl.text = tokenConfig.username;
    _passwordCtrl.text = tokenConfig.password;
    final ackConfig = await TokenSenderService.loadAcknowledgeConfig();
    _ackUrlCtrl.text = ackConfig.url;
    _ackUsernameCtrl.text = ackConfig.username;
    _ackPasswordCtrl.text = ackConfig.password;
  }

  Future<void> _ensurePermissions() async {
    if (_checkingPermissions) return;
    _checkingPermissions = true;
    await ScheduledCallService.requestAndroidPermissions();
    await _refreshPermissionStatus();
    _checkingPermissions = false;
  }

  Future<void> _refreshPermissionStatus() async {
    final n = await Permission.notification.status;
    final e = await ScheduledCallService.exactAlarmAllowed();
    final f = await ScheduledCallService.fullScreenIntentAllowed();
    final b = await ScheduledCallService.isBatteryOptimizationIgnored();
    if (!mounted) return;
    setState(() {
      _notificationAllowed = n.isGranted;
      _exactAlarmAllowed = e;
      _fullScreenIntentAllowed = f;
      _batteryUnrestricted = b;
      _testStatus = _buildPermissionStatus();
    });
  }

  String _buildPermissionStatus() {
    if (!_notificationAllowed) return 'Allow notification permission so Android can show the incoming call alert.';
    if (!_exactAlarmAllowed) return 'Allow exact alarms for this app so scheduled calls can trigger on time.';
    if (!_fullScreenIntentAllowed) return 'Allow full-screen intents so Android can open the call UI automatically.';
    if (!_batteryUnrestricted) return 'Everything else is ready. Remove battery restrictions if your phone still blocks closed-app calls.';
    return 'Everything is ready. Test calls and FCM calls should work.';
  }

  Future<void> _startTestCall() async {
    await _refreshPermissionStatus();
    final notificationStatus = await Permission.notification.request();
    if (!notificationStatus.isGranted) return _setTest('Notification permission is required so Android can show the incoming call alert.');
    if (!await ScheduledCallService.exactAlarmAllowed()) {
      await ScheduledCallService.openExactAlarmSettings();
      return _setTest('Enable exact alarms for this app in system settings, then try again.');
    }
    if (!await ScheduledCallService.fullScreenIntentAllowed()) {
      await ScheduledCallService.openFullScreenIntentSettings();
      return _setTest('Enable full-screen intent access for this app, then try again.');
    }
    _foregroundTimer?.cancel();
    _foregroundTimer = null;
    switch (_delay) {
      case _CallDelay.now:
        await ScheduledCallService.cancelScheduled();
        FakeCallRouter.showIncomingCall(callerName: _caller, message: _message);
        break;
      case _CallDelay.sec3:
        await _scheduleDelayed(const Duration(seconds: 3));
        break;
      case _CallDelay.sec5:
        await _scheduleDelayed(const Duration(seconds: 5));
        break;
    }
  }

  Future<void> _setTest(String text) async {
    if (!mounted) return;
    setState(() => _testStatus = text);
  }

  Future<void> _scheduleDelayed(Duration d) async {
    await ScheduledCallService.scheduleIn(delay: d, callerName: _caller, message: _message);
    if (mounted) setState(() => _testStatus = 'Scheduled in ${d.inSeconds}s. Press Home or lock the phone to test the incoming call flow.');
    _foregroundTimer = Timer(d, () async {
      await ScheduledCallService.cancelScheduled();
      if (!mounted) return;
      FakeCallRouter.showIncomingCall(callerName: _caller, message: _message);
    });
  }

  Future<void> _cancelPending() async {
    _foregroundTimer?.cancel();
    _foregroundTimer = null;
    await ScheduledCallService.cancelScheduled();
    if (mounted) setState(() => _testStatus = 'Cancelled pending call.');
  }

  Future<void> _sendToken() async {
    final token = FirebaseMessagingService.token.value;
    final url = _urlCtrl.text.trim(), username = _usernameCtrl.text.trim(), password = _passwordCtrl.text;
    if (token == null || token.isEmpty) return setState(() => _sendStatus = 'Token is not ready yet. Wait a moment and try again.');
    if (url.isEmpty || username.isEmpty || password.isEmpty) return setState(() => _sendStatus = 'Fill in URL, username, and password first.');
    setState(() { _sendingToken = true; _sendStatus = null; });
    try {
      await TokenSenderService.saveConfig(TokenSenderConfig(url: url, username: username, password: password));
      final result = await TokenSenderService.sendToken(url: url, username: username, password: password, token: token);
      if (mounted) setState(() => _sendStatus = result);
    } catch (e) {
      if (mounted) setState(() => _sendStatus = 'Send failed: $e');
    } finally {
      if (mounted) setState(() => _sendingToken = false);
    }
  }

  Future<void> _saveAcknowledgeConfig() async {
    final url = _ackUrlCtrl.text.trim(), username = _ackUsernameCtrl.text.trim(), password = _ackPasswordCtrl.text;
    if (url.isEmpty || username.isEmpty || password.isEmpty) return setState(() => _ackConfigStatus = 'Fill in acknowledge URL, username, and password.');
    setState(() { _savingAckConfig = true; _ackConfigStatus = null; });
    try {
      await TokenSenderService.saveAcknowledgeConfig(AcknowledgeConfig(url: url, username: username, password: password));
      if (mounted) setState(() => _ackConfigStatus = 'Acknowledge configuration saved.');
    } catch (e) {
      if (mounted) setState(() => _ackConfigStatus = 'Save failed: $e');
    } finally {
      if (mounted) setState(() => _savingAckConfig = false);
    }
  }

  Future<void> _acknowledgePayload(PayloadHistoryEntry entry) async {
    if (entry.isAcknowledged || _acknowledgingIds.contains(entry.id)) return;
    final url = _ackUrlCtrl.text.trim(), username = _ackUsernameCtrl.text.trim(), password = _ackPasswordCtrl.text;
    if (url.isEmpty || username.isEmpty || password.isEmpty) {
      return setState(() {
        _historyStatus = 'Set up Acknowledge Configuration first, then try again.';
      });
    }
    setState(() {
      _historyStatus = null;
      _acknowledgingIds.add(entry.id);
    });
    try {
      final statusCode = await TokenSenderService.sendAcknowledgement(url: url, username: username, password: password, originalFcmData: entry.originalFcmData);
      if (statusCode == 200) {
        await PayloadHistoryService.markAcknowledged(entry.id);
      } else if (mounted) {
        setState(() => _historyStatus = 'Acknowledge failed for ${entry.callerName}. HTTP $statusCode');
      }
    } catch (e) {
      if (mounted) setState(() => _historyStatus = 'Acknowledge failed: $e');
    } finally {
      if (mounted) setState(() => _acknowledgingIds.remove(entry.id));
    }
  }

  String _formatTime(DateTime value) {
    final hour = value.hour == 0 ? 12 : value.hour > 12 ? value.hour - 12 : value.hour;
    final minute = value.minute.toString().padLeft(2, '0');
    final suffix = value.hour >= 12 ? 'PM' : 'AM';
    return '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}  $hour:$minute $suffix';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[
                Color(0xFFE8F7F3),
                Color(0xFFF4F7F3),
                Color(0xFFFFF3E7),
              ],
            ),
          ),
          child: SafeArea(
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.86),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: const Color(0xFFD5E5E0)),
                  ),
                  child: const TabBar(
                    labelColor: Color(0xFF0B6E79),
                    unselectedLabelColor: Color(0xFF6D7A8A),
                    labelStyle: TextStyle(fontWeight: FontWeight.w700),
                    indicator: BoxDecoration(color: Color(0xFFE1F3EF), borderRadius: BorderRadius.all(Radius.circular(18))),
                    padding: EdgeInsets.all(6),
                    tabs: [
                      Tab(icon: Icon(Icons.history_rounded), text: 'History'),
                      Tab(icon: Icon(Icons.tune_rounded), text: 'Configure'),
                      Tab(icon: Icon(Icons.add_ic_call_outlined), text: 'Test call'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(child: TabBarView(children: [_tab(_buildHistoryTab(theme)), _tab(_buildConfigureTab(theme)), _tab(_buildTestTab(theme))])),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _tab(Widget child) => ListView(
    padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
    children: [
      Card(
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: const Color(0xFFDDE8E5)),
            boxShadow: const <BoxShadow>[
              BoxShadow(color: Color(0x120F172A), blurRadius: 24, offset: Offset(0, 12)),
            ],
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[Colors.white, Color(0xFFFBFEFD)],
            ),
          ),
          child: child,
        ),
      ),
    ],
  );

  Widget _buildTestTab(ThemeData theme) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    _SectionEyebrow(icon: Icons.wifi_calling_3_rounded, text: 'Call testing'),
    const SizedBox(height: 10),
    Text('Test the incoming call flow', style: theme.textTheme.titleLarge),
    const SizedBox(height: 6),
    Text('Use these controls to trigger the incoming UI locally and verify permissions.', style: theme.textTheme.bodyMedium?.copyWith(color: const Color(0xFF667085), height: 1.45)),
    const SizedBox(height: 18),
    Wrap(spacing: 10, runSpacing: 10, children: [_StatusChip(label: 'Notifications', ok: _notificationAllowed), _StatusChip(label: 'Exact alarm', ok: _exactAlarmAllowed), _StatusChip(label: 'Full screen', ok: _fullScreenIntentAllowed), _StatusChip(label: 'Battery', ok: _batteryUnrestricted)]),
    const SizedBox(height: 18),
    Text('Delay', style: theme.textTheme.titleSmall),
    const SizedBox(height: 10),
    Wrap(spacing: 10, runSpacing: 10, children: _CallDelay.values.map((d) => ChoiceChip(label: Text(d == _CallDelay.now ? 'Call now' : '${d == _CallDelay.sec3 ? "3" : "5"}s delay'), selected: _delay == d, onSelected: (_) => setState(() => _delay = d))).toList(growable: false)),
    const SizedBox(height: 18),
    TextField(controller: _callerCtrl, decoration: const InputDecoration(labelText: 'Caller name', border: OutlineInputBorder())),
    const SizedBox(height: 12),
    TextField(controller: _messageCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'Message spoken after accept', border: OutlineInputBorder())),
    const SizedBox(height: 16),
    Row(children: [
      Expanded(child: ElevatedButton.icon(onPressed: _startTestCall, icon: const Icon(Icons.call), style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)), label: Text(_delay == _CallDelay.now ? 'Start now' : 'Schedule ${_delay == _CallDelay.sec3 ? "3s" : "5s"}'))),
      const SizedBox(width: 12),
      OutlinedButton(onPressed: _cancelPending, child: const Text('Cancel')),
    ]),
    const SizedBox(height: 16),
    Wrap(spacing: 10, runSpacing: 10, children: [
      OutlinedButton.icon(onPressed: _ensurePermissions, icon: const Icon(Icons.security), label: const Text('Check permissions')),
      OutlinedButton.icon(onPressed: ScheduledCallService.openExactAlarmSettings, icon: const Icon(Icons.alarm), label: const Text('Exact alarm')),
      OutlinedButton.icon(onPressed: ScheduledCallService.openFullScreenIntentSettings, icon: const Icon(Icons.open_in_full), label: const Text('Full-screen')),
      OutlinedButton.icon(onPressed: ScheduledCallService.openBatteryOptimizationSettings, icon: const Icon(Icons.battery_alert), label: const Text('Battery')),
    ]),
    if (_testStatus != null) ...[const SizedBox(height: 16), _InfoPanel(icon: Icons.info_outline, text: _testStatus!, color: const Color(0xFF0F8B8D))],
  ]);

  Widget _buildConfigureTab(ThemeData theme) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    _SectionEyebrow(icon: Icons.hub_outlined, text: 'Backend setup'),
    const SizedBox(height: 10),
    Text('Send your device token to a backend', style: theme.textTheme.titleLarge),
    const SizedBox(height: 6),
    Text('Use this tab to inspect the FCM token, send it to your server, and save acknowledgement settings.', style: theme.textTheme.bodyMedium?.copyWith(color: const Color(0xFF667085), height: 1.45)),
    const SizedBox(height: 18),
    Text('Firebase device token', style: theme.textTheme.titleSmall),
    const SizedBox(height: 10),
    ValueListenableBuilder<String?>(valueListenable: FirebaseMessagingService.token, builder: (context, token, _) {
      final text = token == null || token.isEmpty ? 'Fetching token...' : token;
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFF6FAF9),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFD7E8E4)),
        ),
        child: SelectableText(text, style: theme.textTheme.bodyMedium?.copyWith(height: 1.45)),
      );
    }),
    const SizedBox(height: 18),
    TextField(controller: _urlCtrl, decoration: const InputDecoration(labelText: 'Token URL', hintText: 'https://example.com/device-token', border: OutlineInputBorder())),
    const SizedBox(height: 12),
    TextField(controller: _usernameCtrl, decoration: const InputDecoration(labelText: 'Token username', border: OutlineInputBorder())),
    const SizedBox(height: 12),
    TextField(controller: _passwordCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'Token password', border: OutlineInputBorder())),
    const SizedBox(height: 16),
    SizedBox(width: double.infinity, child: ElevatedButton.icon(onPressed: _sendingToken ? null : _sendToken, icon: _sendingToken ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.send), style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)), label: Text(_sendingToken ? 'Sending...' : 'Send token'))),
    if (_sendStatus != null) ...[const SizedBox(height: 16), _InfoPanel(icon: Icons.cloud_done, text: _sendStatus!, color: const Color(0xFF355C7D))],
    const SizedBox(height: 24),
    Text('Acknowledge Configuration', style: theme.textTheme.titleLarge),
    const SizedBox(height: 6),
    Text('These details are used by the Acknowledge button in History. The request sends the original FCM data plus `acknowledge: true`.', style: theme.textTheme.bodyMedium?.copyWith(color: const Color(0xFF667085), height: 1.45)),
    const SizedBox(height: 18),
    TextField(controller: _ackUrlCtrl, decoration: const InputDecoration(labelText: 'Acknowledge URL', hintText: 'https://example.com/acknowledge', border: OutlineInputBorder())),
    const SizedBox(height: 12),
    TextField(controller: _ackUsernameCtrl, decoration: const InputDecoration(labelText: 'Acknowledge username', border: OutlineInputBorder())),
    const SizedBox(height: 12),
    TextField(controller: _ackPasswordCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'Acknowledge password', border: OutlineInputBorder())),
    const SizedBox(height: 16),
    SizedBox(width: double.infinity, child: ElevatedButton.icon(onPressed: _savingAckConfig ? null : _saveAcknowledgeConfig, icon: _savingAckConfig ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.save), style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)), label: Text(_savingAckConfig ? 'Saving...' : 'Save acknowledge config'))),
    if (_ackConfigStatus != null) ...[const SizedBox(height: 16), _InfoPanel(icon: Icons.verified, text: _ackConfigStatus!, color: const Color(0xFF7B5EA7))],
  ]);

  Widget _buildHistoryTab(ThemeData theme) => ValueListenableBuilder<List<PayloadHistoryEntry>>(
    valueListenable: PayloadHistoryService.history,
    builder: (context, history, _) {
      if (history.isEmpty) {
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _SectionEyebrow(icon: Icons.mark_chat_read_outlined, text: 'Live history'),
          const SizedBox(height: 10),
          Text('FCM payload history', style: theme.textTheme.titleLarge),
          const SizedBox(height: 6),
          Text('Only push payloads received from Firebase are stored here. Local test calls are excluded.', style: theme.textTheme.bodyMedium?.copyWith(color: const Color(0xFF667085), height: 1.45)),
          const SizedBox(height: 18),
          const _InfoPanel(icon: Icons.history_toggle_off, text: 'No FCM payloads received yet. Send a Firebase data message to start filling this history.', color: Color(0xFFB56576)),
        ]);
      }
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _SectionEyebrow(icon: Icons.mark_chat_read_outlined, text: 'Live history'),
        const SizedBox(height: 10),
        Text('FCM payload history', style: theme.textTheme.titleLarge),
        const SizedBox(height: 6),
        Text('Only push payloads received from Firebase are stored here. Local test calls are excluded.', style: theme.textTheme.bodyMedium?.copyWith(color: const Color(0xFF667085), height: 1.45)),
        if (_historyStatus != null) ...[
          const SizedBox(height: 16),
          _InfoPanel(icon: Icons.error_outline, text: _historyStatus!, color: const Color(0xFFC15A34)),
        ],
        const SizedBox(height: 18),
        ...history.map((entry) {
          final acknowledging = _acknowledgingIds.contains(entry.id);
          return Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBFC),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFFF0D7E0)),
              boxShadow: const <BoxShadow>[
                BoxShadow(color: Color(0x10C15A34), blurRadius: 14, offset: Offset(0, 8)),
              ],
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(color: const Color(0xFFFCE7EE), borderRadius: BorderRadius.circular(999)),
                  child: Text(entry.callerName, style: theme.textTheme.labelLarge?.copyWith(color: const Color(0xFF8D4056), fontWeight: FontWeight.w700)),
                ),
                const Spacer(),
                Text(_formatTime(entry.receivedAt), style: theme.textTheme.labelMedium?.copyWith(color: const Color(0xFF8A7E86))),
              ]),
              const SizedBox(height: 12),
              Text(entry.message.isEmpty ? 'No spoken text in payload.' : entry.message, style: theme.textTheme.bodyMedium?.copyWith(height: 1.45)),
              if (entry.originalFcmData.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text('Original FCM data', style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                SelectableText(const JsonEncoder.withIndent('  ').convert(entry.originalFcmData), style: theme.textTheme.bodySmall?.copyWith(color: const Color(0xFF5E5561), height: 1.45)),
              ],
              const SizedBox(height: 14),
              Align(
                alignment: Alignment.centerRight,
                child: ElevatedButton.icon(
                  onPressed: entry.isAcknowledged || acknowledging ? null : () => _acknowledgePayload(entry),
                  icon: acknowledging ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : Icon(entry.isAcknowledged ? Icons.check_circle : Icons.task_alt),
                  label: Text(entry.isAcknowledged ? 'Acknowledged' : acknowledging ? 'Sending...' : 'Acknowledge'),
                ),
              ),
            ]),
          );
        }).toList(growable: false),
      ]);
    },
  );
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.ok});
  final String label; final bool ok;
  @override
  Widget build(BuildContext context) {
    final bg = ok ? const Color(0xFFE6F8F2) : const Color(0xFFFFEFE9);
    final fg = ok ? const Color(0xFF177C59) : const Color(0xFFC15A34);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [Icon(ok ? Icons.check_circle : Icons.error_outline, size: 16, color: fg), const SizedBox(width: 6), Text(label, style: TextStyle(color: fg, fontWeight: FontWeight.w700))]),
    );
  }
}

class _SectionEyebrow extends StatelessWidget {
  const _SectionEyebrow({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFE7F5F2),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: const Color(0xFF0B6E79)),
          const SizedBox(width: 8),
          Text(text, style: const TextStyle(color: Color(0xFF0B6E79), fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _InfoPanel extends StatelessWidget {
  const _InfoPanel({required this.icon, required this.text, required this.color});
  final IconData icon; final String text; final Color color;
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: color.withOpacity(0.08), borderRadius: BorderRadius.circular(20)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Icon(icon, color: color), const SizedBox(width: 10), Expanded(child: Text(text, style: TextStyle(color: color, height: 1.45, fontWeight: FontWeight.w600)))]),
    );
  }
}
