import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Modern blue loading overlay displayed during save or sync operations.
class SavingOverlay extends StatelessWidget {
  const SavingOverlay({
    super.key,
    required this.isSaving,
    required this.message,
    required this.child,
  });

  final bool isSaving;
  final String message;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    const bluePrimary = Color(0xFF2563EB);
    const blueCyan = Color(0xFF0EA5E9);

    return Stack(
      children: [
        child,
        if (isSaving) ...[
          const ModalBarrier(
            dismissible: false,
            color: Color(0x660F172A),
          ),
          Center(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 32),
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF162032) : Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: bluePrimary.withAlpha(isDark ? 110 : 55),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: bluePrimary.withAlpha(65),
                    blurRadius: 28,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: [
                          bluePrimary.withAlpha(30),
                          blueCyan.withAlpha(24),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: const Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 46,
                          height: 46,
                          child: CircularProgressIndicator(
                            strokeWidth: 3.5,
                            color: bluePrimary,
                            backgroundColor: Color(0xFFDBEAFE),
                          ),
                        ),
                        Icon(
                          Icons.cloud_done_outlined,
                          size: 20,
                          color: AppTheme.primaryIndigo,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Mohon tunggu sebentar...',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: isDark
                          ? const Color(0xFF94A3B8)
                          : const Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
