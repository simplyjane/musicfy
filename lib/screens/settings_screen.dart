import 'package:flutter/material.dart';
import '../services/google_auth_service.dart';
import '../services/sync_engine.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _auth = GoogleAuthService.instance;
  final _sync = SyncEngine.instance;
  int _pendingCount = 0;

  @override
  void initState() {
    super.initState();
    _auth.addListener(_onAuthChanged);
    _sync.addListener(_onSyncChanged);
    _loadPendingCount();
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    _sync.removeListener(_onSyncChanged);
    super.dispose();
  }

  void _onAuthChanged() => setState(() {});
  void _onSyncChanged() => setState(() {});

  Future<void> _loadPendingCount() async {
    final count = await _sync.getPendingCount();
    if (mounted) setState(() => _pendingCount = count);
  }

  Future<void> _connectDrive() async {
    final success = await _auth.signIn();
    if (success) {
      // Download any existing sheets from Drive
      await _sync.downloadAllFromDrive();
      // Then upload local changes
      await _sync.syncAll();
      _loadPendingCount();
    }
  }

  Future<void> _disconnectDrive() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Disconnect Google Drive'),
        content: const Text(
            'Your sheets will remain on this device but will no longer sync to Google Drive.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Disconnect'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _auth.signOut();
    }
  }

  Future<void> _syncNow() async {
    await _sync.syncAll();
    _loadPendingCount();
  }

  @override
  Widget build(BuildContext context) {
    final isSignedIn = _auth.isSignedIn;
    final user = _auth.currentUser;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          // Google Drive section
          const _SectionHeader(title: 'Google Drive'),
          if (isSignedIn) ...[
            ListTile(
              leading: const CircleAvatar(child: Icon(Icons.person)),
              title: Text(user?.displayName ?? 'Connected'),
              subtitle: Text(user?.email ?? ''),
              trailing: TextButton(
                onPressed: _disconnectDrive,
                child: const Text('Disconnect'),
              ),
            ),
            ListTile(
              leading: Icon(
                _sync.state == SyncState.syncing
                    ? Icons.sync
                    : _sync.state == SyncState.error
                        ? Icons.sync_problem
                        : Icons.sync,
                color: _sync.state == SyncState.error ? Colors.red : null,
              ),
              title: Text(_sync.state == SyncState.syncing
                  ? 'Syncing...'
                  : _sync.state == SyncState.error
                      ? 'Sync Error'
                      : 'Sync Status'),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_sync.lastSyncTime != null)
                    Text(
                        'Last sync: ${_formatTime(_sync.lastSyncTime!)}'),
                  if (_pendingCount > 0)
                    Text('$_pendingCount sheet(s) pending sync'),
                  if (_sync.errorMessage != null)
                    Text(_sync.errorMessage!,
                        style: const TextStyle(color: Colors.red, fontSize: 12)),
                ],
              ),
              trailing: _sync.state == SyncState.syncing
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child:
                          CircularProgressIndicator(strokeWidth: 2),
                    )
                  : TextButton(
                      onPressed: _syncNow,
                      child: const Text('Sync Now'),
                    ),
            ),
          ] else
            ListTile(
              leading: const Icon(Icons.cloud_off),
              title: const Text('Not Connected'),
              subtitle: const Text(
                  'Connect to back up your sheets and sync across devices'),
              trailing: ElevatedButton(
                onPressed: _connectDrive,
                child: const Text('Connect'),
              ),
            ),

          const Divider(),

          // About section
          const _SectionHeader(title: 'About'),
          const ListTile(
            leading: Icon(Icons.music_note),
            title: Text('Musicfy'),
            subtitle: Text('Version 1.0.0'),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Theme.of(context).primaryColor,
        ),
      ),
    );
  }
}
