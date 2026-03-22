import 'dart:ui';

import 'package:flutter/material.dart';

import '../design/app_text_styles.dart';
import '../design/design_tokens.dart';

class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    this.tone = GlassPanelTone.graphite,
    this.title,
    this.subtitle,
    this.trailing,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  final GlassPanelTone tone;
  final String? title;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(28);

    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          decoration: BoxDecoration(
            gradient: SparrowGradients.panel(tone),
            borderRadius: radius,
            border: Border.all(color: SparrowColors.border),
            boxShadow: SparrowShadows.panel(tone),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color.fromRGBO(255, 255, 255, 0.12),
                        Color.fromRGBO(255, 255, 255, 0.0),
                      ],
                      stops: [0.0, 0.58],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: padding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (title != null || subtitle != null || trailing != null)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (title != null)
                                  Text(
                                    title!,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge
                                        ?.copyWith(
                                          fontWeight: FontWeight.w700,
                                          color: SparrowColors.foreground,
                                        ),
                                  ),
                                if (subtitle != null) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    subtitle!,
                                    style: SparrowTextStyles.supporting(
                                      context,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (trailing != null) ...[
                            const SizedBox(width: 12),
                            trailing!,
                          ],
                        ],
                      ),
                    if (title != null || subtitle != null || trailing != null)
                      const SizedBox(height: 12),
                    child,
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
