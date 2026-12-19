import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

/// The one list row of the app: tracks, artists, playlists and the queue.
class TrackRow extends StatelessWidget {
  const TrackRow({
    super.key,
    required this.leading,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.onTap,
    this.onLongPress,
    this.titleColor,
    this.subtitleColor,
  });

  final Widget leading;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Color? titleColor;
  final Color? subtitleColor;

  @override
  Widget build(BuildContext context) {
    // Its own Material so it still works inside a reorder drag proxy.
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSize.rowHeight),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpace.page,
              AppSpace.s,
              trailing == null ? AppSpace.page : AppSpace.s,
              AppSpace.s,
            ),
            child: Row(
              children: [
                leading,
                const SizedBox(width: AppSpace.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppType.rowTitle.copyWith(color: titleColor),
                      ),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppType.meta.copyWith(color: subtitleColor),
                      ),
                    ],
                  ),
                ),
                if (trailing != null) trailing!,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
