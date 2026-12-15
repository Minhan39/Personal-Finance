import 'package:flutter/material.dart';

import 'nordic_christmas_effects.dart';

/// Standard Nordic Pine & Warm Candlelight screen shell with optional
/// draped golden fairy lights and gentle winter snow motes.
class ModuleScaffold extends StatelessWidget {
  const ModuleScaffold({
    super.key,
    required this.title,
    required this.children,
    this.subtitle,
    this.actions,
    this.onRefresh,
    this.floatingActionButton,
    this.showBack = true,
    this.showFestiveLights = false,
    this.spacing = 14,
  });

  final String title;
  final String? subtitle;
  final List<Widget> children;
  final List<Widget>? actions;
  final Future<void> Function()? onRefresh;
  final Widget? floatingActionButton;
  final bool showBack;
  final bool showFestiveLights;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final festive = showFestiveLights && isFestiveEnabled(context);
    final list = ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        16,
        festive ? 22 : 10,
        16,
        120,
      ),
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) SizedBox(height: spacing),
          children[i],
        ],
      ],
    );

    final bodyContent = onRefresh == null
        ? list
        : RefreshIndicator(
            color: scheme.primary,
            backgroundColor: scheme.surfaceContainerLow,
            onRefresh: onRefresh!,
            child: list,
          );

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        automaticallyImplyLeading: showBack,
        titleSpacing: showBack ? 4 : 16,
        actions: actions == null
            ? null
            : [...actions!, const SizedBox(width: 6)],
        title: subtitle == null
            ? Text(title)
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title),
                  Text(
                    subtitle!,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
      ),
      floatingActionButton: floatingActionButton,
      body: showFestiveLights
          ? GentleSnowfallOverlay(
              height: 200,
              flakeCount: 14,
              child: Stack(
                children: [
                  bodyContent,
                  const Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: NordicFairyLightsStrip(height: 28),
                  ),
                ],
              ),
            )
          : bodyContent,
    );
  }
}
