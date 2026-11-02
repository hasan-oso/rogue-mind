import 'package:flutter/material.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import '../../core/icons.dart';
import '../../services/progress_service.dart';

class EconomyLogScreen extends StatelessWidget {
  const EconomyLogScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final progress = ProgressService.instance;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Economy Log (Test Mode)'),
        leading: IconButton(
          icon: const Icon(AppIcons.back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle, color: AppColors.primary),
            tooltip: 'Grant Test Currencies',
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
                  return const Center(
                    child: Text('No economy transactions recorded yet.', style: TextStyle(color: AppColors.textSecondary)),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(AppSizes.space16),
                  itemCount: logs.length,
                  separatorBuilder: (_, _) => const SizedBox(height: AppSizes.space8),
                  itemBuilder: (context, index) {
                    final item = logs[index];
                    final isGrant = item.type == 'grant';
                    final timeStr = '${item.timestamp.hour.toString().padLeft(2, '0')}:${item.timestamp.minute.toString().padLeft(2, '0')}:${item.timestamp.second.toString().padLeft(2, '0')}';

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
                          '$timeStr • Bal: ${item.newBalance} ${item.currency}',
                          style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.textSecondary),
                        ),
                        trailing: Text(
                          '${isGrant ? "+" : "-"}${item.amount} ${item.currency}',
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
