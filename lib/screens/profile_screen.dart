import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../services/nearby_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late TextEditingController _nameCtrl;
  bool _editing = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final svc = context.read<NearbyService>();
    _nameCtrl = TextEditingController(text: svc.userName);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveName() async {
    if (_nameCtrl.text.trim().isEmpty) return;
    setState(() => _saving = true);
    await context.read<NearbyService>().setUserName(_nameCtrl.text.trim());
    if (mounted) {
      setState(() {
        _saving = false;
        _editing = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Display name updated')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<NearbyService>(builder: (context, svc, _) {
      return Scaffold(
        backgroundColor: AppTheme.neutral,
        appBar: AppBar(
          backgroundColor: AppTheme.neutral,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: AppTheme.textPrimary),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text('Profile', style: Theme.of(context).textTheme.headlineSmall),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(height: 1, color: AppTheme.borderColor),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Avatar section
            Center(
              child: Column(
                children: [
                  Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withOpacity(0.1),
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: AppTheme.primary.withOpacity(0.4), width: 2),
                    ),
                    child: const Icon(Icons.person_outline_rounded,
                        color: AppTheme.primary, size: 38),
                  ),
                  const SizedBox(height: 14),
                  Text(svc.userName,
                      style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 4),
                  Text(
                    svc.userId.length > 20
                        ? '${svc.userId.substring(0, 20)}...'
                        : svc.userId,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ).animate().fadeIn().scale(begin: const Offset(0.9, 0.9)),

            const SizedBox(height: 32),

            SectionHeader(title: 'DISPLAY NAME'),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _editing
                            ? TextField(
                          controller: _nameCtrl,
                          autofocus: true,
                          style: Theme.of(context)
                              .textTheme
                              .bodyLarge
                              ?.copyWith(color: AppTheme.textPrimary),
                          decoration: const InputDecoration(
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding: EdgeInsets.zero,
                            isDense: true,
                          ),
                        )
                            : Text(svc.userName,
                            style: Theme.of(context)
                                .textTheme
                                .bodyLarge
                                ?.copyWith(color: AppTheme.textPrimary)),
                      ),
                      if (!_editing)
                        AppIconButton(
                          icon: Icons.edit_outlined,
                          size: 36,
                          onTap: () => setState(() => _editing = true),
                        )
                      else
                        Row(
                          children: [
                            AppIconButton(
                              icon: Icons.close_rounded,
                              size: 36,
                              onTap: () {
                                _nameCtrl.text = svc.userName;
                                setState(() => _editing = false);
                              },
                            ),
                            const SizedBox(width: 6),
                            ElevatedButton(
                              onPressed: _saving ? null : _saveName,
                              style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 8),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: _saving
                                  ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppTheme.neutral),
                              )
                                  : const Text('Save'),
                            ),
                          ],
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text('This name is visible to nearby devices',
                      style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),

            const SizedBox(height: 24),
            SectionHeader(title: 'NETWORK'),
            AppCard(
              child: Column(
                children: [
                  _InfoRow(
                    icon: Icons.broadcast_on_personal_rounded,
                    label: 'Advertising',
                    value: svc.isAdvertising ? 'Active' : 'Off',
                    valueColor: svc.isAdvertising ? AppTheme.primary : AppTheme.textMuted,
                  ),
                  const Divider(height: 24),
                  _InfoRow(
                    icon: Icons.search_rounded,
                    label: 'Discovery',
                    value: svc.isDiscovering ? 'Active' : 'Off',
                    valueColor: svc.isDiscovering ? AppTheme.primary : AppTheme.textMuted,
                  ),
                  const Divider(height: 24),
                  _InfoRow(
                    icon: Icons.devices_rounded,
                    label: 'Connected Devices',
                    value: '${svc.connectedDevices.length}',
                    valueColor: svc.connectedDevices.isNotEmpty
                        ? AppTheme.primary
                        : AppTheme.textMuted,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),
            SectionHeader(title: 'ABOUT'),
            AppCard(
              child: Column(
                children: [
                  _InfoRow(
                      icon: Icons.wifi_off_rounded,
                      label: 'Transport',
                      value: 'WiFi Direct + BT'),
                  const Divider(height: 24),
                  _InfoRow(
                      icon: Icons.lock_outline_rounded,
                      label: 'Encryption',
                      value: 'End-to-end'),
                  const Divider(height: 24),
                  _InfoRow(
                      icon: Icons.cloud_off_rounded,
                      label: 'Server',
                      value: 'None — fully offline'),
                  const Divider(height: 24),
                  _InfoRow(
                      icon: Icons.info_outline_rounded,
                      label: 'Version',
                      value: '1.0.0'),
                ],
              ),
            ),

            const SizedBox(height: 24),
            if (svc.isAdvertising || svc.isDiscovering)
              OutlinedButton.icon(
                onPressed: () {
                  svc.stopAll();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Nearby services stopped')),
                  );
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.destructive,
                  side: const BorderSide(color: AppTheme.destructive),
                  minimumSize: const Size(double.infinity, 48),
                ),
                icon: const Icon(Icons.wifi_off_rounded, size: 16),
                label: const Text('Stop All Nearby Services'),
              ),
          ],
        ),
      );
    });
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppTheme.textMuted),
        const SizedBox(width: 10),
        Expanded(
          child: Text(label,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: AppTheme.textSecondary)),
        ),
        Text(
          value,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: valueColor ?? AppTheme.textPrimary,
          ),
        ),
      ],
    );
  }
}