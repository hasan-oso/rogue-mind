// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get appName => 'Sıfır Gözetim';

  @override
  String get commonOkBtn => 'Tamam';

  @override
  String get commonCancelBtn => 'İptal';

  @override
  String get commonBackBtn => 'Geri';

  @override
  String get commonContinueBtn => 'Devam';

  @override
  String get commonConfirmBtn => 'Onayla';

  @override
  String get commonCloseBtn => 'Kapat';

  @override
  String get commonYesBtn => 'Evet';

  @override
  String get commonNoBtn => 'Hayır';

  @override
  String get commonLocked => 'Kilitli';

  @override
  String get commonFree => 'Ücretsiz';

  @override
  String get commonOwned => 'Sahipsin';

  @override
  String get commonDay => 'Gün';

  @override
  String get commonPoints => 'Puan';

  @override
  String get commonFiles => 'Dosyalar';

  @override
  String get commonResearch => 'Araştırmalar';

  @override
  String get commonLoading => 'Yükleniyor…';

  @override
  String get commonError => 'Bir hata oluştu';

  @override
  String get homePlayBtn => 'Oyna';

  @override
  String get homeDailyBtn => 'Günlük Görev';

  @override
  String get homeLabBtn => 'Laboratuvar';

  @override
  String get homeSettingsBtn => 'Ayarlar';

  @override
  String get homeResumeBtn => 'Maça Devam';

  @override
  String homeStreak(Object n) {
    return '$n günlük seri';
  }

  @override
  String get roleRescuer => 'Kurtarıcı';

  @override
  String get roleRogueAi => 'Başıboş Yapay Zekâ';

  @override
  String get scenarioTitle => 'Senaryo Seç';

  @override
  String scenarioTier(Object n) {
    return 'Kademe $n';
  }

  @override
  String scenarioUnlockBtn(Object n) {
    return '$n dosyayla aç';
  }

  @override
  String scenarioUnlockConfirm(Object n) {
    return 'Bu senaryoyu açmak için $n dosya harcansın mı?';
  }

  @override
  String get scenarioUnlockNotenough =>
      'Yeterli dosya yok. Maçları bitirerek kazan.';

  @override
  String get scenarioDifficultyNormal => 'Normal';

  @override
  String get scenarioDifficultyHard => 'Zor';

  @override
  String get scenarioDifficultyExpert => 'Uzman';

  @override
  String get scenarioDifficultyLockedhint => 'Önceki seviyeyi kazanarak aç';

  @override
  String get prematchTitle => 'Görev Brifingi';

  @override
  String get prematchModifiers => 'Özel Koşullar';

  @override
  String prematchAdaptive(Object n) {
    return 'Rakip uyumu +%$n';
  }

  @override
  String get prematchStartBtn => 'Başla';

  @override
  String get matchPauseBtn => 'Duraklat';

  @override
  String get matchSpeed1Btn => '×1';

  @override
  String get matchSpeed2Btn => '×2';

  @override
  String get matchSpeed4Btn => '×4';

  @override
  String get matchAbilitiesBtn => 'Yetenekler';

  @override
  String get matchMenuBtn => 'Menü';

  @override
  String get matchQuitConfirm =>
      'Şimdi çıkmak maç ödülünü iptal eder. Çıkılsın mı?';

  @override
  String matchDayof(Object d, Object t) {
    return 'Gün $d / $t';
  }

  @override
  String get matchWarningLoss => 'Uyarı: kaybetme sınırına yaklaştın';

  @override
  String get statLossOfControl => 'Kontrol Kaybı';

  @override
  String get statPublicTrust => 'Kamu Güveni';

  @override
  String get statOversightGlobal => 'Gözetim';

  @override
  String get statAiCapability => 'Yetenek';

  @override
  String get statAiStealth => 'Gizlilik';

  @override
  String get statAttention => 'Dikkat';

  @override
  String get statContainmentProgress => 'Sınırlama';

  @override
  String get statAutonomyProgress => 'Özerklik';

  @override
  String get statCountermeasureProgress => 'Karşı Önlemler';

  @override
  String get regionAiPresence => 'Varlık';

  @override
  String get regionOversight => 'Gözetim';

  @override
  String get regionTrust => 'Güven';

  @override
  String get regionCompute => 'Hesaplama Gücü';

  @override
  String get regionConnectivity => 'Bağlantı';

  @override
  String get regionFogged => 'Tahmini veri';

  @override
  String get regionRangeLow => 'Düşük';

  @override
  String get regionRangeMid => 'Orta';

  @override
  String get regionRangeHigh => 'Yüksek';

  @override
  String regionActionRespondBtn(Object n) {
    return 'Müdahale ($n)';
  }

  @override
  String regionActionSpreadBtn(Object n) {
    return 'Yayıl ($n)';
  }

  @override
  String regionActionCooldown(Object n) {
    return '$n gün sonra hazır';
  }

  @override
  String get regionActionNotadjacent => 'Komşu bölgede varlık gerekli';

  @override
  String get tagComputeHub => 'Hesaplama Merkezi';

  @override
  String get tagResearchCluster => 'Araştırma Kümesi';

  @override
  String get tagIndustrialBelt => 'Sanayi Kuşağı';

  @override
  String get tagEmergingMarket => 'Yükselen Pazar';

  @override
  String get tagIslandNetwork => 'Ada Ağı';

  @override
  String get tagRemoteArea => 'Uzak Bölge';

  @override
  String get tagFinancialCenter => 'Finans Merkezi';

  @override
  String get tagDenseMegacity => 'Megakent';

  @override
  String get tagEnergyRich => 'Enerji Zengini';

  @override
  String get tagLowConnectivity => 'Zayıf Bağlantı';

  @override
  String get eventKindNews => 'Haber';

  @override
  String get eventKindCrisis => 'Kriz';

  @override
  String get eventKindOpportunity => 'Fırsat';

  @override
  String get eventKindDecision => 'Karar';

  @override
  String eventCost(Object n) {
    return 'Maliyet: $n puan';
  }

  @override
  String get eventNotenoughpoints => 'Yeterli puan yok';

  @override
  String get eventMilestone => 'Dönüm Noktası';

  @override
  String eventUpcoming(Object n) {
    return '$n gün sonra kriz';
  }

  @override
  String get abilityTitle => 'Yetenek Ağacı';

  @override
  String abilityBuyBtn(Object n) {
    return 'Satın al ($n)';
  }

  @override
  String abilityRequires(Object x) {
    return 'Gerekli: $x';
  }

  @override
  String abilityConflicts(Object x) {
    return 'Çelişir: $x';
  }

  @override
  String get abilityConflictlocked => 'Çelişki nedeniyle kilitli';

  @override
  String get catResearch => 'Araştırma';

  @override
  String get catGovernance => 'Yönetişim';

  @override
  String get catInfrastructure => 'Altyapı';

  @override
  String get catSociety => 'Toplum';

  @override
  String get catResponse => 'Müdahale';

  @override
  String get catReplication => 'Çoğalma';

  @override
  String get catStealth => 'Gizlilik';

  @override
  String get catCapability => 'Yetenek';

  @override
  String get catInfluence => 'Etki';

  @override
  String get catResilience => 'Dayanıklılık';

  @override
  String bubblePoints(Object n) {
    return '+$n puan';
  }

  @override
  String get bubbleAlert => 'Uyarı';

  @override
  String get resultWin => 'Zafer';

  @override
  String get resultNarrowwin => 'Zor Zafer';

  @override
  String get resultLose => 'Yenilgi';

  @override
  String get resultNarrowlose => 'Kıl Payı Yenilgi';

  @override
  String resultDays(Object n) {
    return 'Gün: $n';
  }

  @override
  String resultPeak(Object n) {
    return 'Zirve: $n';
  }

  @override
  String get resultReward => 'Ödül';

  @override
  String get resultDoubled => 'İkiye katlandı!';

  @override
  String get resultAgainBtn => 'Tekrar Oyna';

  @override
  String get resultShareBtn => 'Paylaş';

  @override
  String get resultHomeBtn => 'Menü';

  @override
  String get resultHardunlocked => 'Zor seviye açıldı!';

  @override
  String get resultExpertunlocked => 'Uzman seviyesi açıldı!';

  @override
  String get adOptional => 'İsteğe bağlı ödül';

  @override
  String get adWatchBtn => 'İzle ve kazan';

  @override
  String get adNothanksBtn => 'Hayır, teşekkürler';

  @override
  String get adUnavailable => 'Şu an kullanılamıyor';

  @override
  String adCooldown(Object n) {
    return '$n sn sonra';
  }

  @override
  String get adLimitreached => 'Bu maç için sınıra ulaştın';

  @override
  String get adDailylimit => 'Günlük sınıra ulaştın';

  @override
  String get adFailed => 'Gösterim tamamlanmadı. Hiçbir şey harcanmadı.';

  @override
  String get adHookResearchBoost => 'Puan Desteği';

  @override
  String get adHookDelayOpponent => 'Rakibi Geciktir';

  @override
  String get adHookIntelReport => 'İstihbarat Raporu';

  @override
  String get adHookQuickResponse => 'Hızlı Müdahale';

  @override
  String get adHookEventReroll => 'Olayı Yenile';

  @override
  String get adAdvisor => 'Geçici Danışman';

  @override
  String get adAdvisorDesc => '3 dakika boyunca +%30 puan';

  @override
  String get adDoubleReward => 'Ödülü İkiye Katla';

  @override
  String get adSecondChance => 'İkinci Şans';

  @override
  String get adSecondChanceDesc => 'Kaybın kıyısından maça dön (bir kez)';

  @override
  String get adRewardedinterstitialIntro => '+1 araştırma için kısa bir video?';

  @override
  String get labTitle => 'Laboratuvar';

  @override
  String get labSubtitle => 'Tüm maçlar için kalıcı özellikler';

  @override
  String labCost(Object n) {
    return '$n araştırma';
  }

  @override
  String labAdsprogress(Object a, Object b) {
    return 'Reklamlar $a/$b';
  }

  @override
  String get labWatchBtn => 'İzle';

  @override
  String get labUnlockBtn => 'Aç';

  @override
  String labNeedresearch(Object n) {
    return 'Önce $n araştırma gerekli';
  }

  @override
  String get labDiscounthint => 'Son maçı ikiye katladın: tek reklam yeter';

  @override
  String get labProgressexpired => 'İlerleme süresi doldu';

  @override
  String labPowertotal(Object n) {
    return 'Toplam kolaylık: %$n';
  }

  @override
  String get dailyTitle => 'Günlük Görev';

  @override
  String get dailyModifier => 'Günün koşulu';

  @override
  String get dailyBest => 'En iyi sonuç';

  @override
  String get dailyDone => 'Bugünün görevi tamam';

  @override
  String dailyStreakbonus(Object n) {
    return 'Seri bonusu +$n';
  }

  @override
  String get dailyStartBtn => 'Göreve Başla';

  @override
  String shareCaption(Object role, Object result, Object d) {
    return '$role — $d. günde $result';
  }

  @override
  String get shareCta => 'Yapay zekâyı durdurabilir misin?';

  @override
  String get settingsTitle => 'Ayarlar';

  @override
  String get settingsLanguage => 'Dil';

  @override
  String get settingsSound => 'Ses efektleri';

  @override
  String get settingsMusic => 'Müzik';

  @override
  String get settingsVibration => 'Titreşim';

  @override
  String get settingsPrivacyoptionsBtn => 'Gizlilik Seçenekleri';

  @override
  String get settingsPrivacypolicyBtn => 'Gizlilik Politikası';

  @override
  String get settingsCreditsBtn => 'Emeği Geçenler';

  @override
  String settingsVersion(Object v) {
    return 'Sürüm $v';
  }

  @override
  String get settingsEconomylogBtn => 'Ekonomi Günlüğü';

  @override
  String get settingsResetprogressBtn => 'İlerlemeyi Sil';

  @override
  String get settingsResetconfirm =>
      'Tüm ilerleme kalıcı olarak silinecek. Emin misin?';

  @override
  String get tutorialSkipBtn => 'Eğitimi Atla';

  @override
  String get tutorialNextBtn => 'Anladım';

  @override
  String get creditsFonts => 'Yazı tipleri';

  @override
  String get creditsSounds => 'Sesler';

  @override
  String get creditsIcons => 'Simgeler';

  @override
  String get consentTitle => 'Gizlilik';

  @override
  String get consentIntro =>
      'Bu oyun ücretsizdir ve isteğe bağlı reklamlar gösterir. Seçimlerini ayarlardan değiştirebilirsin.';

  @override
  String get eventDecisionsHeader => 'Kararlar';

  @override
  String get eventEffectsNone => 'Anlık etki yok';

  @override
  String effectRegional(Object label) {
    return '$label (bölgeler)';
  }

  @override
  String effectDays(Object n) {
    return '$n gün';
  }

  @override
  String get settingsInfoEventsTitle => 'Haber pencereleri';

  @override
  String get settingsInfoEventsSub =>
      'Kapalıyken haberler yalnızca şeritte görünür';
}
