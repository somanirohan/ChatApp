import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../services/nearby_service.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'chat_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedTab = 0;
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final svc = context.read<NearbyService>();
      await svc.init();
      final granted = await svc.requestPermissions();
      if (!granted && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Permissions required for nearby discovery')),
        );
      }
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<NearbyService>(
      builder: (context, svc, _) {
        return Scaffold(
          backgroundColor: AppTheme.neutral,
          body: SafeArea(
            child: Column(
              children: [
                _buildHeader(context, svc),
                _buildTabBar(context),
                Expanded(
                  child: _selectedTab == 0
                      ? _buildDiscoveryTab(context, svc)
                      : _buildChatsTab(context, svc),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, NearbyService svc) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('NearbyChat',
                    style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 4),
                Row(
                  children: [
                    if (svc.isAdvertising || svc.isDiscovering)
                      PulsingIndicator(
                        label: svc.isAdvertising && svc.isDiscovering
                            ? 'Active'
                            : svc.isAdvertising
                            ? 'Visible'
                            : 'Scanning',
                      )
                    else
                      Text('Offline',
                          style: Theme.of(context)
                              .textTheme
                              .labelMedium
                              ?.copyWith(color: AppTheme.textMuted)),
                  ],
                ),
              ],
            ),
          ),
          AppIconButton(
            icon: Icons.person_outline_rounded,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ProfileScreen()),
            ),
          ),
          const SizedBox(width: 8),
          AppIconButton(
            icon: svc.isAdvertising || svc.isDiscovering
                ? Icons.wifi_off_rounded
                : Icons.wifi_rounded,
            color: (svc.isAdvertising || svc.isDiscovering)
                ? AppTheme.primary.withOpacity(0.15)
                : null,
            iconColor: (svc.isAdvertising || svc.isDiscovering)
                ? AppTheme.primary
                : null,
            onTap: () => _toggleNearby(svc),
          ),
        ],
      ),
    ).animate().fadeIn().slideY(begin: -0.1);
  }

  Widget _buildTabBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Row(
        children: [
          _tab(context, 0, 'Devices'),
          const SizedBox(width: 8),
          _tab(context, 1, 'Chats'),
        ],
      ),
    );
  }

  Widget _tab(BuildContext context, int index, String label) {
    final selected = _selectedTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedTab = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppTheme.primary : AppTheme.card,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? AppTheme.primary : AppTheme.borderColor,
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: selected ? AppTheme.neutral : AppTheme.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDiscoveryTab(BuildContext context, NearbyService svc) {
    final devices = svc.discoveredDevices
        .where((d) =>
    _searchQuery.isEmpty ||
        d.endpointName.toLowerCase().contains(_searchQuery.toLowerCase()))
        .toList();

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        AppSearchField(
          controller: _searchCtrl,
          hint: 'Search devices...',
          onChanged: (v) => setState(() => _searchQuery = v),
        ),
        const SizedBox(height: 24),
        // Scan controls
        _buildScanCard(context, svc),
        const SizedBox(height: 24),
        SectionHeader(
          title: 'NEARBY DEVICES',
          trailing: devices.isNotEmpty ? '${devices.length} found' : null,
        ),
        if (devices.isEmpty)
          _buildEmptyDevices(context, svc)
        else
          ...devices.asMap().entries.map(
                (e) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: DeviceTile(
                name: e.value.endpointName,
                endpointId: e.value.endpointId,
                isConnected: e.value.isConnected,
                isConnecting: e.value.isConnecting,
                index: e.key,
                onConnect: () => svc.connectToDevice(e.value.endpointId),
                onTap: () => _openChat(context, svc, e.value.endpointId,
                    e.value.endpointName),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildScanCard(BuildContext context, NearbyService svc) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.radar_rounded,
                    color: AppTheme.primary, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Discovery Mode',
                        style: Theme.of(context).textTheme.titleMedium),
                    Text(
                      'Make yourself visible & find nearby peers',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _ActionChip(
                  label: 'Advertise',
                  icon: Icons.broadcast_on_personal_rounded,
                  active: svc.isAdvertising,
                  onTap: () => svc.isAdvertising
                      ? null
                      : svc.startAdvertising(),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ActionChip(
                  label: 'Discover',
                  icon: Icons.search_rounded,
                  active: svc.isDiscovering,
                  onTap: () => svc.isDiscovering
                      ? null
                      : svc.startDiscovery(),
                ),
              ),
            ],
          ),
          if (svc.isAdvertising || svc.isDiscovering) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                backgroundColor: AppTheme.borderColor,
                valueColor: AlwaysStoppedAnimation(AppTheme.primary),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptyDevices(BuildContext context, NearbyService svc) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppTheme.card,
              shape: BoxShape.circle,
              border: Border.all(color: AppTheme.borderColor),
            ),
            child: const Icon(Icons.devices_rounded,
                color: AppTheme.textMuted, size: 28),
          ),
          const SizedBox(height: 16),
          Text(
            svc.isDiscovering ? 'Scanning...' : 'No devices found',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 6),
          Text(
            svc.isDiscovering
                ? 'Looking for nearby peers'
                : 'Tap Discover to start scanning',
            style: Theme.of(context).textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildChatsTab(BuildContext context, NearbyService svc) {
    final connected = svc.connectedDevices;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        AppSearchField(hint: 'Search chats...'),
        const SizedBox(height: 24),
        SectionHeader(title: 'ACTIVE CHATS'),
        if (connected.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: Column(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: AppTheme.card,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppTheme.borderColor),
                  ),
                  child: const Icon(Icons.chat_bubble_outline_rounded,
                      color: AppTheme.textMuted, size: 28),
                ),
                const SizedBox(height: 16),
                Text('No active chats',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(color: AppTheme.textSecondary)),
                const SizedBox(height: 6),
                Text('Connect to a nearby device to start chatting',
                    style: Theme.of(context).textTheme.bodySmall,
                    textAlign: TextAlign.center),
              ],
            ),
          )
        else
          ...connected.asMap().entries.map(
                (e) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _ChatListTile(
                device: e.value,
                messages: svc.getConversation(e.value.endpointId),
                index: e.key,
                onTap: () => _openChat(
                    context, svc, e.value.endpointId, e.value.endpointName),
              ),
            ),
          ),
      ],
    );
  }

  void _toggleNearby(NearbyService svc) {
    if (svc.isAdvertising || svc.isDiscovering) {
      svc.stopAll();
    } else {
      svc.startAdvertising();
      svc.startDiscovery();
    }
  }

  void _openChat(
      BuildContext context, NearbyService svc, String id, String name) {
    svc.activeConversationId = id;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatScreen(endpointId: id, deviceName: name),
      ),
    ).then((_) => svc.activeConversationId = null);
  }
}

class _ActionChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool active;
  final VoidCallback? onTap;

  const _ActionChip({
    required this.label,
    required this.icon,
    required this.active,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: active ? AppTheme.primary.withOpacity(0.1) : AppTheme.cardElevated,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: active ? AppTheme.primary.withOpacity(0.5) : AppTheme.borderColor,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                size: 15,
                color: active ? AppTheme.primary : AppTheme.textMuted),
            const SizedBox(width: 6),
            Text(label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: active ? AppTheme.primary : AppTheme.textSecondary,
                )),
          ],
        ),
      ),
    );
  }
}

class _ChatListTile extends StatelessWidget {
  final dynamic device;
  final List messages;
  final int index;
  final VoidCallback onTap;

  const _ChatListTile({
    required this.device,
    required this.messages,
    required this.index,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final last = messages.isNotEmpty ? messages.last : null;
    return AppCard(
      onTap: onTap,
      child: Row(
        children: [
          Stack(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppTheme.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.primary.withOpacity(0.3)),
                ),
                child: const Icon(Icons.person_outline_rounded,
                    color: AppTheme.primary, size: 22),
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: StatusDot(active: true, size: 10),
              ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(device.endpointName,
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 3),
                Text(
                  last != null ? last.content : 'Tap to chat',
                  style: Theme.of(context).textTheme.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded,
              size: 18, color: AppTheme.textMuted),
        ],
      ),
    ).animate().fadeIn(delay: Duration(milliseconds: index * 60)).slideX(begin: 0.1);
  }
}