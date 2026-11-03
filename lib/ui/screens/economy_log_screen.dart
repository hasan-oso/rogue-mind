import 'package:flutter/material.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import '../../core/icons.dart';
import '../../core/num_format.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/progress_service.dart';

class EconomyLogScreen extends StatelessWidget {
  const EconomyLogScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final progress = ProgressService.instance;
    final l10n = AppLocalizations.of(context);
    final nf = NumFmt.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.economyTitle),
        leading: IconButton(
          icon: const Icon(AppIcons.back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle, color: AppColors.primary),
            tooltip: l10n.economyGrantTooltip,
            onPressed: () {
              progress.grantCurrencies(files: 10, research: 25, reason: 'Debug test grant');
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppSizes.maxContentWidth),
            child: ListenableBuilder(
              listenable: progress,
              builder: (context, _) {
                final logs = progress.economyLog;
                if (logs.isEmpty) {
                  return Center(
                    child: Text(l10n.economyEmpty, style: const TextStyle(color: AppColors.textSecondary)),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(AppSizes.space16),
                  itemCount: logs.length,
                  separatorBuilder: (_, _) => const SizedBox(height: AppSizes.space8),
                  itemBuilder: (context, index) {
                    final item = logs[index];
                    final isGrant = item.type == 'grant';
                    String two(int v) => v < 10 ? '${nf.n(0)}${nf.n(v)}' : nf.n(v);
                    final timeStr = '${two(item.timestamp.hour)}:${two(item.timestamp.minute)}:${two(item.timestamp.second)}';
                    final currencyLabel = item.currency == 'files' ? l10n.commonFiles : l10n.commonResearch;

                    return Card(
                      color: AppColors.surfaceElevated,
                      child: ListTile(
                        dense: true,
                        leading: CircleAvatar(
                          backgroundColor: isGrant ? AppColors.success.withValues(alpha: 0.2) : AppColors.warning.withValues(alpha: 0.2),
                          child: Icon(
                            isGrant ? Icons.arrow_downward : Icons.arrow_upward,
                            color: isGrant ? AppColors.success : AppColors.warning,
                            size: AppSizes.iconSmall,
                          ),
                        ),
                        title: Text(
                          item.reason,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppSizes.fontBody),
                        ),
                        subtitle: Text(
                          l10n.economyBalanceLine(timeStr, nf.n(item.newBalance), currencyLabel),
                          style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.textSecondary),
                        ),
                        trailing: Text(
                          l10n.economyAmountLine(nf.signed(isGrant ? item.amount : -item.amount), currencyLabel),
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: AppSizes.fontBody,
                            color: isGrant ? AppColors.success : AppColors.warning,
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
