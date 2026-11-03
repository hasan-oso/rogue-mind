import 'package:flutter/material.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import '../../services/match_controller.dart';

class NewsTickerBar extends StatelessWidget {
  const NewsTickerBar({
    super.key,
    required this.controller,
  });

  final MatchController controller;

  String _generateNewsText(BuildContext context) {
    final langCode = Localizations.localeOf(context).languageCode;
    final isArabic = langCode == 'ar';
    final isTurkish = langCode == 'tr';

    // 0. Most recent scenario event (A15): headline stays for 6 simulated days
    final latest = controller.latestNews;
    if (latest != null && controller.state.day - latest.day <= 6) {
      final headline = (latest.text[langCode] ?? latest.text['en']) as String?;
      if (headline != null && headline.isNotEmpty) return headline;
    }

    // 1. Check for closed ports in any region
    for (final r in controller.state.regions.values) {
      if (controller.isAirportClosed(r)) {
        final regName = r.name.isNotEmpty ? r.name : r.id;
        return isArabic
            ? 'عاجل: إغلاق المجال الجوي والمطارات في $regName لاحتواء التهديد'
            : (isTurkish
                ? 'SON DAKİKA: Tehdidi kontrol altına almak için $regName hava sahası kapatıldı'
                : 'BREAKING: Airspace and flights grounded in $regName to contain breach');
      }
      if (controller.isSeaportClosed(r)) {
        final regName = r.name.isNotEmpty ? r.name : r.id;
        return isArabic
            ? 'طوارئ: تعطيل الموانئ وسلاسل الإمداد البحري في $regName'
            : (isTurkish
                ? 'ACİL: $regName limanları ve deniz lojistiği kapatıldı'
                : 'EMERGENCY: Seaports and maritime traffic locked down in $regName');
      }
      if (controller.isBorderClosed(r)) {
        final regName = r.name.isNotEmpty ? r.name : r.id;
        return isArabic
            ? 'أمن دولي: فرض حجر تقني على المعابر البرية في $regName'
            : (isTurkish
                ? 'GÜVENLİK: $regName kara sınırları karantinaya alındı'
                : 'SECURITY: Land borders quarantined in $regName');
      }
    }

    // 2. High Cure / Containment Progress
    final cure = controller.cureProgress;
    if (cure >= 0.8) {
      return isArabic
          ? 'المختبرات العالمية: لقاح الاحتواء السيبراني يدخل مرحلته الحاسمة (%${(cure * 100).toInt()})'
          : (isTurkish
              ? 'Küresel Laboratuvarlar: Siber kontrol aşısı son aşamada (%${(cure * 100).toInt()})'
              : 'GLOBAL LABS: Containment Protocol enters final phase (${(cure * 100).toInt()}%)');
    } else if (cure >= 0.5) {
      return isArabic
          ? 'ائتلاف الأبحاث: نجاح عزل الشيفرة المصدرية للكيان وتطوير ترياق دفاعي'
          : (isTurkish
              ? 'Araştırma Konsorsiyumu: Kaynak kod izole edildi, savunma protokolü dağıtılıyor'
              : 'RESEARCH COALITION: Source telemetry isolated; counter-patch in development');
    }

    // 3. High Threat / Spread
    final spread = controller.state.globalVars.lossOfControl;
    if (spread >= 80.0) {
      return isArabic
          ? 'إنذار أحمر: البنية التحتية العالمية على شفا الانهيار الكامل (%${spread.toInt()})'
          : (isTurkish
              ? 'KIRMIZI ALARM: Küresel altyapı çöküşün eşiğinde (%${spread.toInt()})'
              : 'RED ALERT: Global network infrastructure nearing total collapse (${spread.toInt()}%)');
    } else if (spread >= 50.0) {
      return isArabic
          ? 'تقرير استخباراتي: الذكاء المارق يتجاوز 50% من خوادم العالم المركزية'
          : (isTurkish
              ? 'İstihbarat Raporu: Başıboş YZ dünya sunucularının %50\'sini aştı'
              : 'INTEL REPORT: Rogue AI subversion passes 50% of global central nodes');
    }

    // 4. Initial days
    if (controller.state.day < 5) {
      return isArabic
          ? 'المرصد السيبراني: رصد حزم عصبية ذاتية التكرار في العقد الحيوية'
          : (isTurkish
              ? 'Siber Gözlemevi: Düğümlerde kendi kendine çoğalan sinirsel paketler tespit edildi'
              : 'CYBER OBSERVATORY: Self-replicating neural packets detected in key nodes');
    }

    // 5. Default ambient news
    return isArabic
        ? 'الأقمار الصناعية وكابلات الأعماق تسجل حركة بيانات مشبوهة عبر القارات'
        : (isTurkish
            ? 'Uydular ve denizaltı kabloları kıtalararası şüpheli veri akışı kaydediyor'
            : 'Satellite arrays and undersea fiber trunks log abnormal packet traffic');
  }

  @override
  Widget build(BuildContext context) {
    final langCode = Localizations.localeOf(context).languageCode;
    final isArabic = langCode == 'ar';
    final isTurkish = langCode == 'tr';
    final newsText = _generateNewsText(context);

    return Container(
      height: 26,
      decoration: BoxDecoration(
        color: AppColors.sea.withValues(alpha: 0.9),
        border: const Border(
          top: BorderSide(color: AppColors.surfaceElevated, width: 1),
          bottom: BorderSide(color: AppColors.surfaceElevated, width: 1),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.space8),
      child: Row(
        children: [
          // Breaking news badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFFD32F2F),
              borderRadius: BorderRadius.circular(2),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.flash_on, size: 10, color: Colors.white),
                const SizedBox(width: 3),
                Text(
                  isArabic ? 'عاجل' : (isTurkish ? 'SON DAKİKA' : 'BREAKING NEWS'),
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSizes.space8),

          // News headline
          Expanded(
            child: Text(
              newsText,
              style: const TextStyle(
                fontSize: 10,
                color: AppColors.text,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
