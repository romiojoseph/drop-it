import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/utils/url_tracker_cleaner.dart';
import '../../../core/widgets/widgets.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';

enum UrlActionMode { open, copy }

/// Result returned from [UrlActionDialog].
class UrlActionChoice {
  const UrlActionChoice({
    required this.selectedUrl,
    required this.useTrimmed,
    required this.rememberForDomain,
  });

  final String selectedUrl;
  final bool useTrimmed;
  final bool rememberForDomain;
}

/// Prompts the user when trackers/redirects are detected in a URL, offering
/// Open Trimmed/Original or Copy with a live Trimmed/Original switch, plus
/// optional per-domain rule memory.
class UrlActionDialog extends StatefulWidget {
  const UrlActionDialog({super.key, required this.mode, required this.result});

  final UrlActionMode mode;
  final UrlCleanResult result;

  @override
  State<UrlActionDialog> createState() => _UrlActionDialogState();
}

class _UrlActionDialogState extends State<UrlActionDialog> {
  bool _useTrimmed = true;
  bool _rememberForDomain = false;

  @override
  Widget build(BuildContext context) {
    final res = widget.result;
    final isCopy = widget.mode == UrlActionMode.copy;
    final activeUrl = _useTrimmed ? res.cleanedUrl : res.originalUrl;

    return AppDialog(
      size: AppDialogSize.large,
      title: Text(isCopy ? 'Copy Link' : 'Trackers Detected'),
      content: SizedBox(
        width: 540,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (res.unwrappedRedirect) ...[
                Text(
                  'Redirect unwrapped to destination URL.',
                  style: AppTypography.caption.copyWith(color: AppColors.info),
                ),
                const SizedBox(height: AppSpacing.xs),
              ],
              if (res.removedParams.isNotEmpty) ...[
                Text(
                  res.hasUncertain
                      ? 'Removed parameters (includes uncertain params — verify before trimming):'
                      : 'Detected tracking parameters:',
                  style: AppTypography.label.copyWith(
                    color: AppColors.neutral11,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: res.removedParams.map((p) {
                    final color = p.isUncertain
                        ? AppColors.warning
                        : AppColors.primary9;
                    return AppBadge(
                      size: AppChipSize.small,
                      label: '${p.name} (${p.sourceLabel})',
                      variant: p.isUncertain
                          ? AppBadgeVariant.warning
                          : AppBadgeVariant.primary,
                      backgroundColor: color.withValues(alpha: 0.15),
                      foregroundColor: color,
                      borderColor: color.withValues(alpha: 0.5),
                    );
                  }).toList(),
                ),
                const SizedBox(height: AppSpacing.md),
              ] else if (res.rawPathCleaned) ...[
                Text(
                  'Removed tracking suffix from path.',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.neutral11,
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
              ],
              if (isCopy) ...[
                AppSwitchTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.trailing,
                  title: Text(
                    'Trim trackers',
                    style: AppTypography.body.copyWith(
                      color: AppColors.neutral12.withValues(alpha: 0.85),
                    ),
                  ),
                  subtitle: Text(
                    _useTrimmed
                        ? 'Copying cleaned URL'
                        : 'Copying original URL',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.neutral10,
                    ),
                  ),
                  value: _useTrimmed,
                  onChanged: (v) => setState(() => _useTrimmed = v),
                ),
                const SizedBox(height: AppSpacing.lg),
                _UrlPreviewBox(
                  label: _useTrimmed ? 'Trimmed URL' : 'Original URL',
                  url: activeUrl,
                  highlight: _useTrimmed,
                ),
              ] else ...[
                _UrlPreviewBox(
                  label: 'Trimmed URL',
                  url: res.cleanedUrl,
                  highlight: true,
                ),
                const SizedBox(height: AppSpacing.lg),
                _UrlPreviewBox(
                  label: 'Original URL',
                  url: res.originalUrl,
                  highlight: false,
                ),
              ],
              if (res.domain.isNotEmpty && res.removedParams.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
                AppCheckboxTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: _rememberForDomain,
                  title: Text(
                    'Remember parameter choice for ${res.domain}',
                    style: AppTypography.body.copyWith(
                      color: AppColors.neutral11,
                    ),
                  ),
                  onChanged: (v) =>
                      setState(() => _rememberForDomain = v ?? false),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: isCopy
          ? [
              AppButton.text(
                textColor: AppColors.neutral11,
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              const Spacer(),
              AppButton.icon(
                onPressed: () => Navigator.pop(
                  context,
                  UrlActionChoice(
                    selectedUrl: activeUrl,
                    useTrimmed: _useTrimmed,
                    rememberForDomain: _rememberForDomain,
                  ),
                ),
                icon: const PhosphorIcon(PhosphorIconsRegular.copy, size: 16),
                label: Text(_useTrimmed ? 'Copy Trimmed' : 'Copy Original'),
              ),
            ]
          : [
              AppButton.text(
                textColor: AppColors.neutral11,
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              const Spacer(),
              AppButton.outlined(
                onPressed: () => Navigator.pop(
                  context,
                  UrlActionChoice(
                    selectedUrl: res.originalUrl,
                    useTrimmed: false,
                    rememberForDomain: _rememberForDomain,
                  ),
                ),
                child: const Text('Open Original'),
              ),
              AppButton(
                onPressed: () => Navigator.pop(
                  context,
                  UrlActionChoice(
                    selectedUrl: res.cleanedUrl,
                    useTrimmed: true,
                    rememberForDomain: _rememberForDomain,
                  ),
                ),
                child: const Text('Open Trimmed'),
              ),
            ],
    );
  }
}

class _UrlPreviewBox extends StatelessWidget {
  const _UrlPreviewBox({
    required this.label,
    required this.url,
    required this.highlight,
  });

  final String label;
  final String url;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.label.copyWith(
            color: AppColors.neutral11,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Container(
          width: double.infinity,
          padding: AppSpacing.paddingMd,
          decoration: ShapeDecoration(
            color: AppColors.neutral1,
            shape: ContinuousRectangleBorder(
              borderRadius: BorderRadius.circular(AppSpacing.xl),
              side: BorderSide(color: AppColors.neutral4),
            ),
          ),
          child: SelectableText(
            url,
            style: AppTypography.body.copyWith(
              color: AppColors.neutral12.withValues(alpha: 0.8),
              fontWeight: FontWeight.w600,
              height: 1.45,
            ),
          ),
        ),
      ],
    );
  }
}
