import 'dart:io';

import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../shared/models.dart';
import '../shared/repositories.dart';

class PageBody extends StatelessWidget {
  const PageBody({
    super.key,
    required this.children,
    this.padding = const EdgeInsets.fromLTRB(
      AstroSpace.edge,
      12,
      AstroSpace.edge,
      96,
    ),
  });
  final List<Widget> children;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: AstroSpace.maxWidth),
      child: ListView(padding: padding, children: children),
    ),
  );
}

class SectionHeading extends StatelessWidget {
  const SectionHeading(this.title, {super.key, this.action, this.onAction});
  final String title;
  final String? action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 28, bottom: 10),
    child: Row(
      children: [
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleLarge),
        ),
        if (action != null)
          TextButton(onPressed: onAction, child: Text(action!)),
      ],
    ),
  );
}

class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AstroSpace.radius),
      side: BorderSide(color: colors.outlineVariant),
    );
    return Material(
      color: colors.surface,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class StatusLabel extends StatelessWidget {
  const StatusLabel(this.label, {super.key, this.icon, this.color});
  final String label;
  final IconData? icon;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final shade = color ?? Theme.of(context).colorScheme.onSurfaceVariant;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: shade.withValues(alpha: .35)),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, color: shade, size: 13),
              const SizedBox(width: 5),
            ],
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  color: shade,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class EmptyPanel extends StatelessWidget {
  const EmptyPanel({
    super.key,
    required this.title,
    required this.description,
    this.icon = Icons.nightlight_outlined,
    this.action,
    this.onAction,
  });
  final String title;
  final String description;
  final IconData icon;
  final String? action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: Theme.of(context).colorScheme.onSurfaceVariant),
        const SizedBox(height: 10),
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(description),
        if (onAction != null) ...[
          const SizedBox(height: 12),
          OutlinedButton(onPressed: onAction, child: Text(action!)),
        ],
      ],
    ),
  );
}

class LoadingPanel extends StatelessWidget {
  const LoadingPanel({super.key, this.label = 'Loading…'});
  final String label;
  @override
  Widget build(BuildContext context) => Panel(
    child: Row(
      children: [
        const SizedBox.square(
          dimension: 19,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        const SizedBox(width: 14),
        Expanded(child: Text(label)),
      ],
    ),
  );
}

class ErrorPanel extends StatelessWidget {
  const ErrorPanel(this.error, {super.key, this.retry});
  final Object error;
  final VoidCallback? retry;
  @override
  Widget build(BuildContext context) {
    final offline =
        error is FeatureException && (error as FeatureException).offline;
    return EmptyPanel(
      title: offline ? 'Offline' : 'Something went wrong',
      description: error is FeatureException
          ? error.toString()
          : 'Try again in a moment.',
      icon: offline ? Icons.cloud_off_outlined : Icons.error_outline,
      action: 'Retry',
      onAction: retry,
    );
  }
}

class AstroImage extends StatelessWidget {
  const AstroImage(
    this.image, {
    super.key,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
  });
  final String image;
  final BoxFit fit;
  final Alignment alignment;
  Widget _fallback(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: RadialGradient(
        colors: [
          Theme.of(context).colorScheme.outline,
          Theme.of(context).scaffoldBackgroundColor,
        ],
      ),
    ),
    child: const Center(child: Icon(Icons.auto_awesome_outlined, size: 28)),
  );
  @override
  Widget build(BuildContext context) {
    if (image.isEmpty) return _fallback(context);
    return image.startsWith('/')
        ? Image.file(
            File(image),
            fit: fit,
            alignment: alignment,
            errorBuilder: (_, _, _) => _fallback(context),
          )
        : Image.asset(
            'assets/images/$image',
            fit: fit,
            alignment: alignment,
            errorBuilder: (_, _, _) => _fallback(context),
          );
  }
}

class Metric extends StatelessWidget {
  const Metric(this.label, this.value, {super.key, this.icon});
  final String label;
  final String value;
  final IconData? icon;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (icon != null) ...[
        Icon(
          icon,
          size: 17,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        const SizedBox(height: 7),
      ],
      Text(value, style: Theme.of(context).textTheme.titleMedium),
      Text(
        label,
        style: TextStyle(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          fontSize: 12,
        ),
      ),
    ],
  );
}

String sourceLabel(DataSource source) => switch (source) {
  DataSource.demo => 'Demo data',
  DataSource.device => 'Device location',
  DataSource.backend => 'Service data',
  DataSource.estimated => 'Estimated',
  DataSource.measured => 'Measured',
  DataSource.unavailable => 'Unavailable',
};

String namedEnum(Enum value) {
  final name = value.name.replaceAllMapped(
    RegExp('[A-Z]'),
    (match) => ' ${match[0]!.toLowerCase()}',
  );
  return '${name[0].toUpperCase()}${name.substring(1)}';
}

String dateLabel(BuildContext context, DateTime date) =>
    MaterialLocalizations.of(context).formatMediumDate(date.toLocal());
String timeLabel(BuildContext context, DateTime time) =>
    MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(time.toLocal()),
      alwaysUse24HourFormat: true,
    );
String windowLabel(BuildContext context, DateTime start, DateTime end) =>
    '${timeLabel(context, start)}–${timeLabel(context, end)}${end.day == start.day && end.month == start.month && end.year == start.year ? '' : ' · ${dateLabel(context, end)}'}';

void showMessage(BuildContext context, String message) => ScaffoldMessenger.of(
  context,
).showSnackBar(SnackBar(content: Text(message)));

Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String description,
  required String action,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(description),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;
