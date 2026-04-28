import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme/app_theme.dart';

// ── App Card ────────────────────────────────────────────────────────────────

class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final Color? color;
  final double radius;

  const AppCard({
    super.key,
    required this.child,
    this.padding,
    this.onTap,
    this.color,
    this.radius = 16,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color ?? AppTheme.card,
      borderRadius: BorderRadius.circular(radius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        splashColor: AppTheme.primary.withOpacity(0.08),
        highlightColor: AppTheme.primary.withOpacity(0.04),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: AppTheme.borderColor),
          ),
          padding: padding ?? const EdgeInsets.all(16),
          child: child,
        ),
      ),
    );
  }
}

// ── Status Dot ───────────────────────────────────────────────────────────────

class StatusDot extends StatelessWidget {
  final bool active;
  final double size;

  const StatusDot({super.key, required this.active, this.size = 8});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: active ? AppTheme.primary : AppTheme.textMuted,
        boxShadow: active
            ? [BoxShadow(color: AppTheme.primary.withOpacity(0.5), blurRadius: 6)]
            : null,
      ),
    ).animate(onPlay: (c) => c.repeat()).shimmer(
      duration: const Duration(seconds: 2),
      color: active ? AppTheme.primary.withOpacity(0.8) : Colors.transparent,
    );
  }
}

// ── Pulsing Indicator ────────────────────────────────────────────────────────

class PulsingIndicator extends StatefulWidget {
  final String label;
  final Color color;

  const PulsingIndicator({
    super.key,
    required this.label,
    this.color = AppTheme.primary,
  });

  @override
  State<PulsingIndicator> createState() => _PulsingIndicatorState();
}

class _PulsingIndicatorState extends State<PulsingIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1400))
      ..repeat(reverse: true);
    _pulse = Tween<double>(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _pulse,
          builder: (_, __) => Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: widget.color.withOpacity(_pulse.value),
              boxShadow: [
                BoxShadow(
                  color: widget.color.withOpacity(_pulse.value * 0.6),
                  blurRadius: 6 * _pulse.value,
                )
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(widget.label,
            style: Theme.of(context)
                .textTheme
                .labelMedium
                ?.copyWith(color: widget.color)),
      ],
    );
  }
}

// ── Search Field ─────────────────────────────────────────────────────────────

class AppSearchField extends StatelessWidget {
  final TextEditingController? controller;
  final String hint;
  final ValueChanged<String>? onChanged;

  const AppSearchField({
    super.key,
    this.controller,
    this.hint = 'Search',
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
        color: AppTheme.textPrimary,
      ),
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: const Icon(Icons.search_rounded, size: 18),
        prefixIconColor: AppTheme.textMuted,
      ),
    );
  }
}

// ── Icon Action Button ────────────────────────────────────────────────────────

class AppIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final Color? color;
  final Color? iconColor;
  final double size;

  const AppIconButton({
    super.key,
    required this.icon,
    this.onTap,
    this.color,
    this.iconColor,
    this.size = 40,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color ?? AppTheme.card,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppTheme.borderColor),
          ),
          child: Icon(icon, size: size * 0.45, color: iconColor ?? AppTheme.textSecondary),
        ),
      ),
    );
  }
}

// ── Device Tile ───────────────────────────────────────────────────────────────

class DeviceTile extends StatelessWidget {
  final String name;
  final String endpointId;
  final bool isConnected;
  final bool isConnecting;
  final VoidCallback? onConnect;
  final VoidCallback? onTap;
  final int index;

  const DeviceTile({
    super.key,
    required this.name,
    required this.endpointId,
    this.isConnected = false,
    this.isConnecting = false,
    this.onConnect,
    this.onTap,
    this.index = 0,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: isConnected ? onTap : onConnect,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: isConnected
                  ? AppTheme.primary.withOpacity(0.12)
                  : AppTheme.cardElevated,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isConnected ? AppTheme.primary.withOpacity(0.3) : AppTheme.borderColor,
              ),
            ),
            child: Icon(
              Icons.person_outline_rounded,
              color: isConnected ? AppTheme.primary : AppTheme.textMuted,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: AppTheme.textPrimary,
                    )),
                const SizedBox(height: 2),
                Text(
                  endpointId.length > 16 ? '${endpointId.substring(0, 16)}...' : endpointId,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          _buildAction(context),
        ],
      ),
    ).animate().fadeIn(delay: Duration(milliseconds: index * 60)).slideX(begin: 0.1);
  }

  Widget _buildAction(BuildContext context) {
    if (isConnecting) {
      return const SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: AppTheme.primary,
        ),
      );
    }
    if (isConnected) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          StatusDot(active: true),
          const SizedBox(width: 6),
          Text('Connected',
              style: Theme.of(context)
                  .textTheme
                  .labelMedium
                  ?.copyWith(color: AppTheme.primary)),
          const SizedBox(width: 4),
          const Icon(Icons.chevron_right_rounded,
              size: 16, color: AppTheme.textMuted),
        ],
      );
    }
    return ElevatedButton(
      onPressed: onConnect,
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: const Text('Connect'),
    );
  }
}

// ── Section Header ────────────────────────────────────────────────────────────

class SectionHeader extends StatelessWidget {
  final String title;
  final String? trailing;
  final VoidCallback? onTrailingTap;

  const SectionHeader({
    super.key,
    required this.title,
    this.trailing,
    this.onTrailingTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: Theme.of(context).textTheme.labelLarge),
          if (trailing != null)
            GestureDetector(
              onTap: onTrailingTap,
              child: Text(trailing!,
                  style: Theme.of(context)
                      .textTheme
                      .labelMedium
                      ?.copyWith(color: AppTheme.primary)),
            ),
        ],
      ),
    );
  }
}