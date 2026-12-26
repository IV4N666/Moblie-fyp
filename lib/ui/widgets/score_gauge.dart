import 'package:flutter/material.dart';
import '../../models/security_model.dart';
import '../../services/app_settings_service.dart';
import '../theme/app_theme.dart';

class ScoreGauge extends StatelessWidget {
  final int score;
  final double size;

  const ScoreGauge({
    super.key,
    required this.score,
    this.size = 180,
  });

  @override
  Widget build(BuildContext context) {
    final isZh = AppSettingsService().isChinese;
    final color = AppColors.scoreColor(score);
    final bgColor = AppColors.scoreBgColor(score);
    final tier = SecurityTierExtension.fromScore(score);
    final label = tier.localizedName(isZh);

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: size,
            height: size,
            child: const CircularProgressIndicator(
              value: 1.0,
              strokeWidth: 12,
              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFEFEBE9)),
            ),
          ),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.0, end: score / 100.0),
            duration: const Duration(milliseconds: 1100),
            curve: Curves.easeOutCubic,
            builder: (context, value, child) {
              return SizedBox(
                width: size,
                height: size,
                child: CircularProgressIndicator(
                  value: value,
                  strokeWidth: 12,
                  strokeCap: StrokeCap.round,
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                ),
              );
            },
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$score',
                    style: TextStyle(
                      fontSize: size * 0.28,
                      fontWeight: FontWeight.w900,
                      color: const Color(0xFF4E342E),
                      height: 1.0,
                      letterSpacing: -1.0,
                    ),
                  ),
                  Text(
                    isZh ? '满分 100 分' : 'out of 100',
                    style: TextStyle(
                      fontSize: size * 0.072,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF8D6E63),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: bgColor,
                      borderRadius: BorderRadius.circular(16),
                      border:
                          Border.all(color: color.withOpacity(0.3), width: 1.2),
                    ),
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: size * (isZh ? 0.062 : 0.07),
                        fontWeight: FontWeight.bold,
                        color: color,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
