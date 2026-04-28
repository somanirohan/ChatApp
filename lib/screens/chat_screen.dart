import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';
import '../models/chat_message.dart';
import '../services/nearby_service.dart';
import '../theme/app_theme.dart';
import '../widgets/chat_bubble.dart';
import '../widgets/common_widgets.dart';

class ChatScreen extends StatefulWidget {
  final String endpointId;
  final String deviceName;

  const ChatScreen({
    super.key,
    required this.endpointId,
    required this.deviceName,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _inputCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  final FocusNode _focusNode = FocusNode();
  StreamSubscription? _msgSub;
  StreamSubscription? _connSub;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    final svc = context.read<NearbyService>();

    _msgSub = svc.onMessage.listen((msg) {
      if (mounted) {
        setState(() {});
        _scrollToBottom();
      }
    });

    _connSub = svc.onConnectionChange.listen((event) {
      if (event.startsWith('disconnected:${widget.endpointId}') && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Device disconnected')),
        );
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
  }

  @override
  void dispose() {
    _msgSub?.cancel();
    _connSub?.cancel();
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _scrollToBottom({bool animated = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        if (animated) {
          _scrollCtrl.animateTo(
            _scrollCtrl.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        } else {
          _scrollCtrl.jumpTo(_scrollCtrl.position.maxScrollExtent);
        }
      }
    });
  }

  Future<void> _sendMessage() async {
    final text = _inputCtrl.text.trim();
    if (text.isEmpty || _sending) return;

    setState(() => _sending = true);
    _inputCtrl.clear();

    final svc = context.read<NearbyService>();
    await svc.sendMessage(widget.endpointId, text);

    if (mounted) {
      setState(() => _sending = false);
      _scrollToBottom();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<NearbyService>(
      builder: (context, svc, _) {
        final messages = svc.getConversation(widget.endpointId);
        final device = svc.devices[widget.endpointId];
        final isConnected = device?.isConnected ?? false;

        return Scaffold(
          backgroundColor: AppTheme.neutral,
          appBar: _buildAppBar(context, isConnected),
          body: Column(
            children: [
              if (!isConnected) _buildDisconnectedBanner(context),
              Expanded(child: _buildMessageList(context, messages)),
              _buildInputBar(context, isConnected),
            ],
          ),
        );
      },
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context, bool isConnected) {
    return AppBar(
      backgroundColor: AppTheme.neutral,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_rounded, color: AppTheme.textPrimary),
        onPressed: () => Navigator.pop(context),
      ),
      title: Row(
        children: [
          Stack(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppTheme.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: AppTheme.primary.withOpacity(0.3)),
                ),
                child: const Icon(Icons.person_outline_rounded,
                    color: AppTheme.primary, size: 18),
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: StatusDot(active: isConnected, size: 9),
              ),
            ],
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.deviceName,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppTheme.textPrimary,
                    fontWeight: FontWeight.w600,
                  )),
              Text(
                isConnected ? 'Connected · Nearby' : 'Disconnected',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: isConnected ? AppTheme.primary : AppTheme.textMuted,
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        AppIconButton(
          icon: Icons.call_end_rounded,
          iconColor: AppTheme.destructive,
          onTap: () async {
            await context.read<NearbyService>().disconnectFromDevice(widget.endpointId);
            if (mounted) Navigator.pop(context);
          },
        ),
        const SizedBox(width: 16),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(height: 1, color: AppTheme.borderColor),
      ),
    );
  }

  Widget _buildDisconnectedBanner(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: AppTheme.destructive.withOpacity(0.1),
      child: Row(
        children: [
          const Icon(Icons.wifi_off_rounded, size: 14, color: AppTheme.destructive),
          const SizedBox(width: 8),
          Text(
            'Connection lost — messages cannot be sent',
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: AppTheme.destructive),
          ),
        ],
      ),
    ).animate().fadeIn().slideY(begin: -0.5);
  }

  Widget _buildMessageList(BuildContext context, List<ChatMessage> messages) {
    if (messages.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppTheme.card,
                shape: BoxShape.circle,
                border: Border.all(color: AppTheme.borderColor),
              ),
              child: const Icon(Icons.lock_outline_rounded,
                  color: AppTheme.textMuted, size: 26),
            ),
            const SizedBox(height: 14),
            Text('End-to-end encrypted',
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(color: AppTheme.textSecondary)),
            const SizedBox(height: 6),
            Text('Messages stay on your local network',
                style: Theme.of(context).textTheme.bodySmall,
                textAlign: TextAlign.center),
          ],
        ),
      ).animate().fadeIn(delay: 200.ms);
    }

    return ListView.builder(
      controller: _scrollCtrl,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      itemCount: messages.length,
      itemBuilder: (context, i) {
        return ChatBubble(
          message: messages[i],
          showName: !messages[i].isMe,
        ).animate().fadeIn(delay: Duration(milliseconds: i == messages.length - 1 ? 0 : 0));
      },
    );
  }

  Widget _buildInputBar(BuildContext context, bool isConnected) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      decoration: const BoxDecoration(
        color: AppTheme.surface,
        border: Border(top: BorderSide(color: AppTheme.borderColor)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: AppTheme.card,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.borderColor),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _inputCtrl,
                      focusNode: _focusNode,
                      enabled: isConnected,
                      maxLines: 5,
                      minLines: 1,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendMessage(),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppTheme.textPrimary,
                      ),
                      decoration: InputDecoration(
                        hintText: isConnected ? 'Message...' : 'Not connected',
                        hintStyle: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppTheme.textMuted,
                        ),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            child: Material(
              color: isConnected ? AppTheme.primary : AppTheme.card,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                onTap: isConnected ? _sendMessage : null,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isConnected ? AppTheme.primary : AppTheme.borderColor,
                    ),
                  ),
                  child: _sending
                      ? const Padding(
                    padding: EdgeInsets.all(13),
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppTheme.neutral,
                    ),
                  )
                      : Icon(
                    Icons.send_rounded,
                    size: 18,
                    color: isConnected ? AppTheme.neutral : AppTheme.textMuted,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}