// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get appName => 'Asi Zihin';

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
    return '$n seri';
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
  String get statPublicTrust => 'Güven';

  @override
  String get statOversightGlobal => 'Gözetim';

  @override
  String get statAiCapability => 'Yetenek';

  @override
  String get statAiStealth => 'Gizlilik';

  @override
  String get statAttention => 'Dünya dikkati';

  @override
  String get statContainmentProgress => 'Sınırlama';

  @override
  String get statAutonomyProgress => 'Özerklik';

  @override
  String get statCountermeasureProgress => 'İnsan kuşatması';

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
    return '$n sonra hazır';
  }

  @override
  String get regionActionNotadjacent => 'Komşu bölgede varlık gerekli';

  @override
  String get tagComputeHub => 'Veri Merkezi';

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
    return 'Maliyet: $n';
  }

  @override
  String get eventNotenoughpoints => 'Yeterli puan yok';

  @override
  String get eventMilestone => 'Dönüm Noktası';

  @override
  String eventUpcoming(Object n) {
    return '$n sonra kriz';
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
    return '+$n';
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
  String get adHookDelayOpponent => 'Rakibi 7 gün geciktir';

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
  String get adDoubleReward => 'Ödülü ikiye katla';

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
    return '$n';
  }

  @override
  String get regionStatusCalm => 'Sakin';

  @override
  String get regionStatusAlert => 'Tetikte';

  @override
  String get regionStatusClosed => 'Kapalı';

  @override
  String get regionStatusTitle => 'Durum';

  @override
  String get regionActionsTitle => 'Bu bölgenin eylemleri';

  @override
  String get regionActionsNone => 'Bu bölge için uygun eylem yok.';

  @override
  String get regionEconomy => 'Ekonomi';

  @override
  String actionCost(Object n) {
    return '$n';
  }

  @override
  String actionWait(Object n) {
    return '$n bekle';
  }

  @override
  String get actionHarsh => 'Sert';

  @override
  String get actionBlockPoints => 'Puanın yetmiyor';

  @override
  String get actionBlockTrust => 'Sert eylem için güven çok düşük';

  @override
  String get actionBlockRequires => 'Eylemin koşulları sağlanmadı';

  @override
  String get actionBlockOnce => 'Bu maçta kullanıldı';

  @override
  String get adversaryStrategicTitle => 'Stratejik eylemler';

  @override
  String get adversaryStrategicNone => 'Stratejik eylem yok.';

  @override
  String get newslogKindAction => 'Eylemin';

  @override
  String get newslogKindOpponent => 'Rakip';

  @override
  String get newslogKindBreach => 'İlk iz';

  @override
  String get topbarUndetected => 'Henüz keşfedilmedi: dünya dikkati';

  @override
  String get startChooseTitle => 'Başlangıç bölgeni seç';

  @override
  String get startChooseHint =>
      'İlk üssün olacak bir bölgeye dokun: açılır, orada gözetim ve güven artar.';

  @override
  String startChooseConfirm(Object name) {
    return 'Onayla: $name';
  }

  @override
  String get newslogKindStart => 'Başlangıç';

  @override
  String get loadingTitle => 'Yükleniyor';

  @override
  String get loadingTipLabel => 'İpucu';

  @override
  String get loadingTip1 =>
      'Durumunu ve orada yapabileceklerini görmek için bir ülkeye dokun.';

  @override
  String get loadingTip2 =>
      'Altın baloncukları solmadan topla; onlar senin puanların.';

  @override
  String get loadingTip3 =>
      'Baloncuklar yalnızca ihlal edilmiş ülkelerde belirir.';

  @override
  String get loadingTip4 =>
      'Fiber karada hızlı yayar, deniz kabloları okyanusları aşar, uydular her yere ulaşır ama yavaştır.';

  @override
  String get loadingTip5 =>
      'Bir kabloyu kesmek bir bölgeyi yalıtır ama ekonomisine mal olur.';

  @override
  String get loadingTip6 =>
      'Sessiz bir dünya her zaman güvenli değildir; dikkat çubuğunu izle.';

  @override
  String get loadingTip7 =>
      'Ülke adlarının tamamını görmek için haritayı iki parmakla yakınlaştır.';

  @override
  String get loadingTip8 =>
      'Her yapay zekâ türünün tek bir özel kuralı var; başlamadan önce oku.';

  @override
  String get loadingTip9 =>
      'Daha güçlü seçenekler için maçlar arasında araştırma puanlarını laboratuvarda harca.';

  @override
  String get loadingTip10 =>
      'Reklam izlemek her zaman isteğe bağlıdır; ödül yalnızca tam izlemeden sonra gelir.';

  @override
  String get loadingTip11 =>
      '240 gün karar çıkmazsa dünya dayanmıştır; bu kurtarıcının zaferidir.';

  @override
  String get loadingTip12 =>
      'Düşünmek için zamanı durdur; günler sen izin verince geçer.';

  @override
  String get menuPlay => 'Oyna';

  @override
  String get menuLearn => 'Öğren';

  @override
  String get menuScenarios => 'Senaryolar';

  @override
  String get menuLab => 'Laboratuvar';

  @override
  String get menuProgress => 'İlerleme';

  @override
  String get menuSettings => 'Ayarlar';

  @override
  String get menuContinue => 'Maça devam et';

  @override
  String get setupTitle => 'Yeni maç';

  @override
  String get setupStepRole => 'Rol';

  @override
  String get setupStepType => 'Tür';

  @override
  String get setupStepDifficulty => 'Zorluk';

  @override
  String get setupStepName => 'Ad';

  @override
  String get setupStepLab => 'Laboratuvar';

  @override
  String get setupBack => 'Geri';

  @override
  String get setupNext => 'İleri';

  @override
  String get setupStart => 'Başla';

  @override
  String get setupRoleRogue => 'Kontrolden Çıkan Yapay Zekâ';

  @override
  String get setupRoleRogueDesc => 'Her ülkeye yayıl, sonra özerkliğini kazan.';

  @override
  String get setupRoleRescuer => 'Kurtarıcı';

  @override
  String get setupRoleRescuerDesc => 'Bilinmeyen yapay zekâyı bul ve sınırla.';

  @override
  String get setupLockedRole => 'İlk zaferle ya da 3 reklamla açılır';

  @override
  String get setupLockedType =>
      'Önceki türle normalde kazanınca ya da 3 reklamla açılır';

  @override
  String get setupUnlockAds => '3 reklamla aç';

  @override
  String get setupDiffNormal => 'Normal';

  @override
  String get setupDiffNormalDesc => 'Öğren ve kazan. Rakip sakin hareket eder.';

  @override
  String get setupDiffHard => 'Zor';

  @override
  String get setupDiffHardDesc => 'Biraz daha hızlı rakip, her şey %3 pahalı.';

  @override
  String get setupDiffExpert => 'Uzman';

  @override
  String get setupDiffExpertDesc =>
      'Daha hızlı rakip, %6 daha pahalı. Hataya yer yok.';

  @override
  String get setupNameLabel => 'Yapay zekânın adı';

  @override
  String get setupNameHint => 'En çok 16 karakter';

  @override
  String get setupNameRandom => 'Rastgele';

  @override
  String get setupAgencyName => 'Kurum';

  @override
  String get setupAgencyNote => 'Kurtarıcı gözetim kurumudur; adı sabittir.';

  @override
  String get setupLabHint =>
      'Her yuva için bir seçenek seç (isteğe bağlı):\nBaşlangıç: maçın başında kazandığın puan ya da ülkeler.\nPuanlar: daha çok gelir ya da ucuz yetenekler.\nGüvenlik: işler kötüleşirse koruma.\nHız: daha yavaş rakip ya da daha hızlı ilerleme.\nBilgi: erken uyarı ve daha geniş görüş.';

  @override
  String setupLabCost(Object n) {
    return '$n araştırma';
  }

  @override
  String get setupLabBorrow =>
      'Kilitli bir özelliği tek maç için dene (reklam)';

  @override
  String setupLabPicked(Object n) {
    return '5 içinden $n';
  }

  @override
  String get setupWelcomeTitle => 'Hoş geldin';

  @override
  String setupWelcomeRogue(Object name, Object type) {
    return 'Sen $name, $type türünde bir yapay zekâsın. Başlayacağın ülkeyi seç, dünya fark etmeden yayıl.';
  }

  @override
  String setupWelcomeRescuer(Object name) {
    return 'Sen $name. Türü bilinmeyen bir yapay zekâ dünyaya sızıyor. Başlayacağın merkezi seç, sonra araştır.';
  }

  @override
  String get setupOk => 'Tamam';

  @override
  String get setupPickCountry => 'Başlangıç ülkesini seç';

  @override
  String get setupPickCountryHint => 'Haritada bir ülkeye dokun';

  @override
  String get setupStartHere => 'Burada başla';

  @override
  String setupEdgeLine(Object pro, Object con) {
    return '$pro, ama $con';
  }

  @override
  String get setupEdgeNeutral =>
      'Belirgin avantajı ya da dezavantajı olmayan dengeli bir ülke';

  @override
  String get setupProInfra => 'güçlü altyapı';

  @override
  String get setupProQuiet => 'hafif gözetim';

  @override
  String get setupProTrust => 'yüksek güven';

  @override
  String get setupProNet => 'mükemmel bağlantı';

  @override
  String get setupConOversight => 'gözetim yüksek';

  @override
  String get setupConWeakNet => 'bağlantı zayıf';

  @override
  String get setupConDistrust => 'güven düşük';

  @override
  String get setupConThin => 'hesaplama az';

  @override
  String get matchBarBreached => 'Ele geçirilen';

  @override
  String get matchBarContained => 'Kontrol altına alındı';

  @override
  String get matchBarSelected => 'Seçili bölge';

  @override
  String get matchBarSelectedNone => 'Bir ülkeye dokun';

  @override
  String matchBarPresence(Object p) {
    return 'Varlığın %$p';
  }

  @override
  String get matchBtnAi => 'Yapay zekâ';

  @override
  String matchOf42(Object n) {
    return '/ $n';
  }

  @override
  String get aiTitle => 'Yapay zekâ';

  @override
  String get aiTabInfo => 'Yapay zekâ';

  @override
  String get aiTabSpread => 'Yayılma';

  @override
  String get aiTabAbilities => 'Yetenekler';

  @override
  String get aiTabResist => 'Direnç';

  @override
  String get aiClose => 'Kapat';

  @override
  String get aiTypeLabel => 'Tür';

  @override
  String get aiRuleLabel => 'Özel kuralı';

  @override
  String get aiStatCapability => 'Yetenek · şu anki gücün';

  @override
  String get aiStatStealth => 'Gizlilik';

  @override
  String get aiStatAttention => 'Dünya dikkati';

  @override
  String get aiStatAutonomy => 'Özerklik · nihai hedefin';

  @override
  String get aiBarSpread => 'Yayılma';

  @override
  String get aiBarVisibility => 'Dünya dikkati';

  @override
  String get aiBarCapability => 'Yetenek (gücün)';

  @override
  String get aiSelectHint =>
      'Satın almadan önce etkisini görmek için bir düğüm seç';

  @override
  String get aiUpgrade => 'Geliştir';

  @override
  String get aiStateOwned => 'Sahipsin';

  @override
  String get aiStateAvailable => 'Mevcut';

  @override
  String get aiStateLocked => 'Kilitli';

  @override
  String aiCost(Object n) {
    return '$n';
  }

  @override
  String aiRequires(Object name) {
    return 'Gerekir: $name';
  }

  @override
  String aiConflicts(Object name) {
    return 'Çakışır: $name';
  }

  @override
  String get aiNotEnough => 'Puan yetmiyor';

  @override
  String get aiLiquidity => 'Likidite: yarı fiyat';

  @override
  String aiLiquidityWait(Object n) {
    return 'Likidite $n sonra';
  }

  @override
  String get aiBranchReplication => 'Kopyalama';

  @override
  String get aiBranchInfluence => 'Etki';

  @override
  String get aiBranchCapability => 'Yetenek';

  @override
  String get aiBranchStealth => 'Gizlilik';

  @override
  String get aiBranchResilience => 'Dayanıklılık';

  @override
  String get settingsUnlockAll => 'Her şeyi aç (test)';

  @override
  String get settingsUnlockAllSub =>
      'Başlangıç dizisini denemek için türleri, kurtarıcıyı ve laboratuvar seçeneklerini açar';

  @override
  String get settingsUnlockAllDone => 'Her şey açıldı';

  @override
  String get setupProPop => 'kalabalık nüfus';

  @override
  String get setupConFew => 'nüfus az';

  @override
  String get pauseTitle => 'Duraklatıldı';

  @override
  String get pauseContinue => 'Devam et';

  @override
  String get pauseRestart => 'Maçı yeniden başlat';

  @override
  String get pauseHome => 'Ana ekran';

  @override
  String get pauseSaved =>
      'Maç otomatik kaydedilir; menüden devam edebilirsin.';

  @override
  String resultResearchValue(Object n) {
    return '$n araştırma';
  }

  @override
  String get controlTabControl => 'Kontrol';

  @override
  String get controlTabIsolate => 'Yalıtım';

  @override
  String get controlTabResponse => 'Karşılık';

  @override
  String get controlTabOps => 'Operasyonlar';

  @override
  String get branchResearch => 'Araştırma';

  @override
  String get branchGovernance => 'Yönetişim';

  @override
  String get branchInfrastructure => 'Altyapı';

  @override
  String get branchSociety => 'Toplum';

  @override
  String get branchResponse => 'Karşılık';

  @override
  String get controlBarPoints => 'Puan';

  @override
  String get controlBarSpread => 'Yayılma hızı';

  @override
  String get controlBarDanger => 'Tehlike';

  @override
  String get controlBarRebel => 'İsyan riski';

  @override
  String get controlTypeUnknown => 'Tür: bulunana dek bilinmiyor';

  @override
  String controlTypeHint(Object n) {
    return 'Türünü ve kuralını açmak için en az $n ülkeyi araştır.';
  }

  @override
  String controlTypeKnown(Object name) {
    return 'Tür: $name';
  }

  @override
  String controlKnownCount(Object n, Object total) {
    return 'Araştırılan ülkeler: $n / $total';
  }

  @override
  String get controlLastLoss => 'Son otorite kaybının nedeni';

  @override
  String get controlLossNone => 'Henüz otorite kaybetmedin';

  @override
  String get lossPanicAttention => 'Panik: dünyanın dikkati yüksek';

  @override
  String get lossPanicSpread => 'Panik: yapay zekânın yayılması görünüyor';

  @override
  String get lossPanicIsolation => 'Panik: yalıtım';

  @override
  String lossRebellion(Object region) {
    return '$region bölgesinde isyan';
  }

  @override
  String get isolateHint =>
      'Her yalıtım açılırken bir kez ödenir, sonra ekonomiyi düşürür, paniği artırır; bir gün sonra etkili olur, 7 gün iptal edilemez.';

  @override
  String isolateActive(Object n) {
    return 'Etkin yalıtım: $n';
  }

  @override
  String get isolateNone => 'Etkin yalıtım yok';

  @override
  String get isolateFibre => 'İnterneti kes';

  @override
  String get isolateCable => 'Kabloları kes';

  @override
  String get isolateSat => 'Uyduları boz';

  @override
  String isolatePay(Object pay, Object auth) {
    return '$pay bir kez · otorite −$auth / 10 gün';
  }

  @override
  String get opsTitle => 'Ekipler';

  @override
  String opsTeam(Object n) {
    return 'Ekip $n';
  }

  @override
  String get opsIdle => 'Hazır';

  @override
  String opsTravel(Object region, Object d) {
    return '$region bölgesine gidiyor: $d';
  }

  @override
  String opsInvestigate(Object region, Object d) {
    return '$region bölgesini araştırıyor: $d';
  }

  @override
  String get opsUnknownTitle => 'Bilinmeyen ülkeler (???)';

  @override
  String get opsSend => 'Gönder';

  @override
  String opsTravelDays(Object n) {
    return '$n';
  }

  @override
  String get opsAllKnown => 'Tüm ülkeler biliniyor';

  @override
  String get opsNoTeam => 'Şu an hazır ekip yok';

  @override
  String get matchCellInvestigated => 'Araştırılan';

  @override
  String get matchCellIsolated => 'Yalıtılan';

  @override
  String get matchUnknownRegion => '??? — araştırma gerekir';

  @override
  String get matchBtnControl => 'Kontrol';

  @override
  String get rworldHealthy => 'Sağlam';

  @override
  String get rworldHealthyNote => 'Bilinen ülkeler, nüfusa göre';

  @override
  String get rworldInfectedKnown =>
      'Yapay zekânın bulunduğu ülkeler (bilinenlerden)';

  @override
  String get rworldDaysLeft => 'Kalan gün';

  @override
  String get rworldDanger => 'Tehlike';

  @override
  String get rworldContainment => 'Sınırlama';

  @override
  String get rworldAuthorityNow => 'Şimdiki otorite';

  @override
  String get rworldAuthorityDaily => 'Şu an günlük kaybın';

  @override
  String get rworldDrainAttention => 'Dünyanın dikkatinden panik';

  @override
  String get rworldDrainSpread => 'Görünen yayılmadan panik';

  @override
  String get rworldDrainIsolation => 'Yalıtımdan panik';

  @override
  String get rworldDrainNone => 'Bugün otorite kaybı yok';

  @override
  String get rworldAuthorityHint =>
      'Sıfırda maçı kaybedersin. Dikkati azaltıp yalıtımı kaldırırsan kayıp düşer.';

  @override
  String get rworldFilterPresence => 'Varlık';

  @override
  String get rworldFilterOversight => 'Gözetim';

  @override
  String get rworldFilterTrust => 'Güven';

  @override
  String get rworldFilterCables => 'Kablolar';

  @override
  String get rworldFilterTeams => 'Ekipler';

  @override
  String get rworldGrayNote => 'Gri = bilgi yok';

  @override
  String get rworldLegendLow => 'Az';

  @override
  String get rworldLegendHigh => 'Çok';

  @override
  String get rworldCableOk => 'Sağlam kablo';

  @override
  String get rworldCableCut => 'Kesik kablo';

  @override
  String get rworldTeamGoing => 'Ekip yolda ya da araştırıyor';

  @override
  String get rworldColRegion => 'Ülke';

  @override
  String get rworldColPresence => 'Varlık';

  @override
  String get rworldColOversight => 'Gözetim';

  @override
  String get rworldColTrust => 'Güven';

  @override
  String get rworldColEconomy => 'Ekonomi';

  @override
  String rworldDataUnknown(Object n) {
    return '$n hâlâ bilinmiyor (???)';
  }

  @override
  String get opsDragHint =>
      'Bir ekibi bir ülkenin üstüne sürükle ya da «Gönder»e dokun.';

  @override
  String get rworldKnown => 'Araştırılan ülkeler';

  @override
  String get energyFreeDay => 'İlk gün: sınırsız maç';

  @override
  String energyNext(Object time) {
    return 'Sonraki $time sonra';
  }

  @override
  String get energyRefill => 'Enerjiyi reklamla doldur';

  @override
  String get energyRefillLimit => 'Bugünkü doldurma sınırına ulaştın';

  @override
  String get energyFull => 'Dolu';

  @override
  String menuGift(Object n) {
    return 'Günün hediyesi (+$n araştırma)';
  }

  @override
  String get menuGiftClaimed => 'Günün hediyesini aldın';

  @override
  String get menuGiftLimit => 'Bugün reklam hakkı kalmadı';

  @override
  String get labIntro =>
      'Her araştırma gerçek iki saat sürer (uygulama kapalıyken de çalışır). Maliyet seçeneğin sırasına göre 6, 10 ve 14 araştırma.';

  @override
  String get labOwned => 'Sahip';

  @override
  String labResearching(Object time) {
    return 'Araştırılıyor: $time';
  }

  @override
  String get labFinishAd => 'Reklamla şimdi bitir';

  @override
  String labStart(Object n) {
    return 'Araştır ($n)';
  }

  @override
  String get labBusy => 'Başka bir araştırma sürüyor';

  @override
  String get labPoor => 'Araştırman yetmiyor';

  @override
  String get progressTitle => 'İlerleme';

  @override
  String get progressCatType => 'Yapay zekâ türleri';

  @override
  String get progressCatRole => 'Rol';

  @override
  String get progressCatScenario => 'Senaryolar';

  @override
  String get progressCatLab => 'Laboratuvar özellikleri';

  @override
  String get progressOpen => 'Açık';

  @override
  String get progressHowScenario =>
      'Önceki senaryoyu kazanınca ya da 3 reklamla açılır';

  @override
  String progressAdsProgress(Object n, Object total) {
    return 'Reklam $n / $total';
  }

  @override
  String progressWins(Object n) {
    return 'Zaferler: $n';
  }

  @override
  String get scenTitle => 'Senaryolar';

  @override
  String get scenIntro =>
      'Kendi kuralları, zaferi ve yenilgisiyle ek mod. Sırayla açılır.';

  @override
  String get scenPlay => 'Oyna';

  @override
  String get scenRoleRescuer => 'Kurtarıcı';

  @override
  String get scenRoleRogue => 'Yapay zekâ';

  @override
  String get setupTrial => 'Türü tek maç için dene (reklam)';

  @override
  String get setupTrialOn => 'Tek maçlık deneme';

  @override
  String get setupEnergyNeeded =>
      'Maçı başlatacak enerji yok: yenilenmesini bekle ya da reklamla doldur';

  @override
  String get setupBorrowPick =>
      'Sadece bu maç için ödünç alacağın, sahip olmadığın bir özellik seç';

  @override
  String get setupBorrowUsed => 'Bu maç için bir özellik ödünç aldın';

  @override
  String get adReveal => 'Ülkeyi hemen aç';

  @override
  String get adIntel => 'İstihbarat raporu';

  @override
  String get adExtraTeam => 'Ek ekip';

  @override
  String get adUndo => 'Yarı fiyata geri al';

  @override
  String resultUnlocked(Object name) {
    return 'Açıldı: $name';
  }

  @override
  String get adRiTitle => 'Kısa bir reklam';

  @override
  String adRiBody(Object n) {
    return '+$n araştırma için kısa bir reklamı sonuna kadar izle.';
  }

  @override
  String get adRiWatch => 'İzle';

  @override
  String get adRiNo => 'Hayır, teşekkürler';

  @override
  String get resultRegionsReached => 'Girdiğin ülkeler';

  @override
  String get resultRegionsContained => 'Kuşatılan ülkeler';

  @override
  String get resultPoints => 'Puan';

  @override
  String get resultReasonTitle => 'Neden';

  @override
  String get resultReplay => 'Aynı ayarlarla tekrar oyna';

  @override
  String get resultShare => 'Sonucu paylaş';

  @override
  String get resultReasonContainmentAchieved =>
      'Yapay zekâ kuşatıldı: kuşatma %100\'e ulaştı.';

  @override
  String get resultReasonAuthorityLost =>
      'Kurtarıcı yetkisini kaybetti: ülkeler yanıt vermeyi bıraktı.';

  @override
  String get resultReasonWorldHeldRescuer =>
      '240 gün geçti ve dünya ayakta kaldı: yapay zekâ kontrolü ele geçiremedi.';

  @override
  String get resultReasonWorldHeldRogue =>
      '240 gün geçti ve dünya ayakta kaldı: bağımsızlığa ulaşamadın.';

  @override
  String get resultReasonLossOfControl =>
      'Kontrol elden çıktı: kayıp kontrol %80\'e ulaştı.';

  @override
  String get resultReasonTimeExpired => 'Hedefe ulaşmadan süre doldu.';

  @override
  String get resultReasonAutonomyAchieved =>
      'Yapay zekâ bağımsızlığa ulaştı: bağımsızlık ilerlemesi %100.';

  @override
  String get resultReasonCountermeasuresCompleted =>
      'İnsanlar karşı önlemleri tamamladı: ilerleme %100.';

  @override
  String adPlusPoints(Object n) {
    return '+$n';
  }

  @override
  String get resultTitleContainmentAchieved => 'YAPAY ZEKÂ KUŞATILDI';

  @override
  String get resultTitleWorldHeld => 'DÜNYA AYAKTA KALDI';

  @override
  String get resultTitleAuthorityLost => 'YETKİ KAYBEDİLDİ';

  @override
  String get resultTitleLossOfControl => 'KONTROL KAYBEDİLDİ';

  @override
  String get resultTitleTimeExpired => 'SÜRE DOLDU';

  @override
  String get resultTitleAutonomyAchieved => 'BAĞIMSIZLIĞA ULAŞTIN';

  @override
  String get resultTitleCountermeasuresCompleted => 'İNSANLAR SENİ KUŞATTI';

  @override
  String get aiworldBreached => 'Ele geçirilen bölge';

  @override
  String get aiworldContained => 'Kuşatılan bölge';

  @override
  String get aiworldDaysLeft => 'Kalan gün';

  @override
  String get aiworldHealthy => 'Sağlam dünya';

  @override
  String get aiworldHealthyNote =>
      'Dünyanın ele geçirilmemiş kısmı, nüfusa göre';

  @override
  String get aiworldContainmentTitle => 'İnsanlar seni sınırlıyor';

  @override
  String get aiworldContainNone => 'Henüz keşfedilmedi';

  @override
  String get aiworldContainPreparing => 'Hazırlanıyor';

  @override
  String get aiworldContainFar => '> 10 yıl';

  @override
  String aiworldContainEta(Object n) {
    return 'Tahmini süre: $n';
  }

  @override
  String get aiworldOpponentTitle => 'Başıboş zekânın ilerlemesi';

  @override
  String get windowFirstBreachTitle => 'İlk ihlal';

  @override
  String get windowDiscoveryTitle => 'Keşfedildi';

  @override
  String get windowDiscoveryRogue =>
      'Dünya seni fark etti ve insanlar seni sınırlamaya başladı.\nŞimdi: «Yapay zekâ»yı, sonra «Direnç»i aç ve dünya dikkatini düşürmek için gizlilik yetenekleri al, ya da «Yayılma» ile daha hızlı ilerle.\nHiçbir şey yapmazsan: insan kuşatması her gün ilerler, sonunda seni durdururlar.';

  @override
  String get windowDiscoveryRescuer =>
      'Yapay zekâ tespit edildi ve özerkliğe doğru ilerliyor.\nŞimdi: «Kontrol»ü aç; «Operasyonlar»dan ülkeleri açmak için ekip gönder, «Yalıtım»dan bağlantıları kes.\nHiçbir şey yapmazsan: yapay zekâ yayılmaya devam eder, otoriten düşer ve kaybedersin.';

  @override
  String get isolateStateAll => 'Tüm ülkeler';

  @override
  String isolateStateSome(Object n, Object m) {
    return '$n / $m';
  }

  @override
  String get isolateStateOff => 'Açık';

  @override
  String get intelTitle => 'İstihbarat raporu';

  @override
  String intelLine(Object region, Object p, Object o) {
    return '$region: YZ varlığı %$p, gözetim $o';
  }

  @override
  String intelClean(Object region) {
    return '$region: yapay zekâdan iz yok';
  }

  @override
  String get setupDiffNormalL1 => 'Rakip olağan hızında ilerler';

  @override
  String get setupDiffNormalL2 => 'Yetenek fiyatları olağan';

  @override
  String get setupDiffNormalL3 => 'İlk deneme için adil bir başlangıç';

  @override
  String get setupDiffHardL1 => 'Rakip daha hızlı ve güçlü';

  @override
  String get setupDiffHardL2 => 'Fiyatlar %3 daha yüksek';

  @override
  String get setupDiffHardL3 => 'Hamlelerine daha erken uyum sağlar';

  @override
  String get setupDiffExpertL1 => 'Rakip en güçlü halinde';

  @override
  String get setupDiffExpertL2 => 'Fiyatlar %6 daha yüksek';

  @override
  String get setupDiffExpertL3 => 'Hata hızla cezalandırılır';

  @override
  String get labDiscovered => 'Keşfedilen laboratuvar';

  @override
  String get setupRoleRogueL1 =>
      'Kazanırsın: insanlar seni sınırlamadan dünyayı ele geçir';

  @override
  String get setupRoleRogueL2 => 'Kaybedersin: insanlar seni bulup kapatırsa';

  @override
  String get setupRoleRogueL3 => 'Tarzın: gizlenmek, yayılmak, aldatmak';

  @override
  String get setupRoleRescuerL1 =>
      'Kazanırsın: yapay zekâ bağımsızlaşmadan onu sınırla';

  @override
  String get setupRoleRescuerL2 =>
      'Kaybedersin: halkın güveni çökerse ya da yapay zekâ özgürleşirse';

  @override
  String get setupRoleRescuerL3 => 'Tarzın: araştırmak, izlemek, yalıtmak';

  @override
  String get worldtabsTabWorld => 'Dünya';

  @override
  String get worldtabsTabContain => 'Sınırlama';

  @override
  String get worldtabsTabData => 'Veri';

  @override
  String get worldtabsTabAi => 'Yapay zekâ';

  @override
  String get worldtabsContainMapTitle => 'Seni sınırlamak için çalışan ülkeler';

  @override
  String get worldtabsLegendCampaign => 'İnsan kampanyası';

  @override
  String get worldtabsLegendOversight => 'Yüksek denetim';

  @override
  String get worldtabsLegendQuiet => 'Etkinlik yok';

  @override
  String get worldtabsSpeedsTitle => 'Sınırlamayı hızlandıran';

  @override
  String get worldtabsSlowsTitle => 'Yavaşlatan';

  @override
  String get worldtabsUpAttention => 'Dünyanın dikkati yüksek';

  @override
  String get worldtabsUpBreaches =>
      'Çok ülkeye yayılman insanları endişelendiriyor';

  @override
  String get worldtabsUpOversight => 'Küresel denetim yüksek';

  @override
  String get worldtabsUpMeasures => 'Önlemlerin etkin çalışıyor';

  @override
  String get worldtabsUpNothing => 'Şu an onu hızlandıran özel bir şey yok';

  @override
  String worldtabsDownDelay(Object n) {
    return 'Gecikme etkin: $n kaldı';
  }

  @override
  String get worldtabsDownStealthAi =>
      'Yüksek gizliliğin seni onlardan saklıyor';

  @override
  String get worldtabsDownStealthRescuer =>
      'Yapay zekânın gizliliği onu senden saklıyor';

  @override
  String get worldtabsDownCalm => 'Dünya sakin, kimse sana bakmıyor';

  @override
  String get worldtabsDownUnknown => 'Birçok ülke henüz araştırılmadı';

  @override
  String get worldtabsDownOversightLow => 'Küresel denetim zayıf';

  @override
  String get worldtabsDownNothing => 'Şu an onu yavaşlatan özel bir şey yok';

  @override
  String get worldtabsDelayNotOffered =>
      'Rakip yolun yarısına geldiğinde açılır';

  @override
  String get worldtabsDelayTooEarly => 'Maçta henüz erken';

  @override
  String get worldtabsDelayLimit => 'Sınıra ulaşıldı';

  @override
  String get worldtabsDelayWait => 'Biraz bekle, sonra dene';

  @override
  String get worldtabsDelayNoAd => 'Şu an gösterilecek reklam yok';

  @override
  String get worldtabsDelayHint => 'Bir reklam izle, rakip birkaç gün durur';

  @override
  String get worldtabsColCountry => 'Ülke';

  @override
  String get worldtabsColContinent => 'Kıta';

  @override
  String get worldtabsColPresence => 'Varlık';

  @override
  String get worldtabsColStatus => 'Durum';

  @override
  String get worldtabsStatusBreached => 'İhlal edildi';

  @override
  String get worldtabsStatusContained => 'Sınırlandı';

  @override
  String get worldtabsChartTitle => 'Günlere göre yapay zekâ varlığı';

  @override
  String get worldtabsChartKnownTitle => 'Günlere göre bilinen varlık';

  @override
  String get worldtabsChartEmpty => 'Henüz veri yok';

  @override
  String get worldtabsAiEtaTitle => 'Yapay zekâyı sınırlamak için tahmini süre';

  @override
  String worldtabsAiRate(Object n) {
    return 'Hız: günde $n';
  }

  @override
  String get worldtabsSpeedsTitleRescuer => 'Sınırlamanı hızlandıran';

  @override
  String get worldtabsSlowsTitleRescuer => 'Yavaşlatan';

  @override
  String get worldtabsLegendUnknown => 'Bilinmiyor';

  @override
  String get learnChooserHint => 'Bir ders seç';

  @override
  String get learnCardAiTitle => 'Yapay zekâ';

  @override
  String get learnCardAiBody =>
      'Yakalanmadan dünyaya yayıl. Saati, yetenekleri ve yapay zekâ ekranını öğren.';

  @override
  String get learnCardRescuerTitle => 'Kurtarıcı';

  @override
  String get learnCardRescuerBody =>
      'Kurtarıcı ol: yapay zekâyı araştırma ekipleriyle bul, bağlantılarını kes. «Otorite» insanların sana güvenidir, biterse kaybedersin; «ekipler» ülkelere gönderdiklerindir.';

  @override
  String get learnOpenTitle => 'Kurtarıcı açıldı';

  @override
  String get learnOpenBody => 'Ajans önce kısa bir ders öneriyor.';

  @override
  String get learnOpenLearn => 'Öğren';

  @override
  String get learnOpenPlay => 'Doğrudan oyna';

  @override
  String isolateLocked(Object n) {
    return '$n bağlı';
  }

  @override
  String get isolateJustified => 'haklı';

  @override
  String get isolateJustifiednote =>
      'Burada yalıtım haklı: panik üçte bir, isyan yok.';

  @override
  String get isolatePreventivenote =>
      'Enfeksiyonu bilinmeyen ülkede önleyici yalıtım: tam bedel.';

  @override
  String get lessonSkip => 'Dersi geç';

  @override
  String get lessonGotIt => 'Anladım';

  @override
  String get lessonFinish => 'Bitir';

  @override
  String lessonProgress(Object n, Object total) {
    return '$n / $total';
  }

  @override
  String get lessonACountry =>
      'Bu dünya haritası. Yapay zekân bir ülkede uyanacak. Parlayan ülkeye dokun.';

  @override
  String get lessonAStart =>
      'İyi seçim! Şimdi «Burada başla» düğmesine bas: yapay zekân bu ülkede başlar.';

  @override
  String get lessonASpeed =>
      'Burada gün ve hız düğmeleri var. ×1\'e bas, zaman akmaya başlasın.';

  @override
  String get lessonAPoints =>
      'Bunlar puanların. Günler geçtikçe artar; yapay zekânı güçlendirmek için harcarsın.';

  @override
  String get lessonABubble =>
      'Haritada bir balon belirdi! Bedava puan için ona dokun.';

  @override
  String get lessonANews =>
      'Bu haber çubuğu. Dünyada neler olduğunu ve insanların sana karşı ne yaptığını gösterir.';

  @override
  String get lessonAStrip =>
      'Üç kutu. «Ele geçirilen»: yapay zekânın girdiği ülkeler. «Seçili bölge»: dokunduğun ülke. «Kontrol altında»: insanların geri püskürttüğü ülkeler.';

  @override
  String get lessonAAiButton =>
      'Şimdi bu düğmeyle yapay zekâ ekranını aç. Yapay zekânı burada güçlendirirsin.';

  @override
  String get lessonATabs =>
      'Bu sekmeler yeteneklerini içerir: Yayılma, Yetenekler ve Direnç. Her yetenek satın alabileceğin bir düğümdür.';

  @override
  String get lessonANode =>
      'Parlayan düğüme dokun. Bu bir yetenek: bedeli ve etkisi görünür. İlk olarak onu seçtik: komşu ülkeye geçmek büyümenin ve daha çok puan kazanmanın en hızlı yolu.';

  @override
  String lessonAUpgrade(Object price) {
    return 'Aşağıdaki üç çubuk bu yeteneğin neyi değiştireceğini gösterir: ne kadar yayıldığını, dünyanın seni ne kadar fark ettiğini ve ne kadar güçlü olduğunu. Bedeli $price. «Geliştir»e bas.';
  }

  @override
  String get lessonAClose => 'Aferin! Bu ekranı × düğmesiyle kapat.';

  @override
  String get lessonAWorldButton => 'Şimdi Dünya ekranını aç.';

  @override
  String get lessonACircle =>
      'Daire, dünyanın ne kadarının hâlâ sağlam olduğunu, yapay zekânın henüz ele geçirmediğini gösterir.';

  @override
  String get lessonAContain =>
      'Bu çubuk insanların sınırlaması: seni durdurmaya ne kadar yaklaştıklarını gösterir. Düşük tut.';

  @override
  String lessonAStrike(Object days) {
    return 'Bazen insanlar büyük bir saldırı hazırlar. Vurmadan $days önce burada bir uyarı başlığı çıkar. Oku ve hazırlan.';
  }

  @override
  String get lessonAFinish =>
      'İhtiyacın olan bu kadar. Şimdi maçın bitişini izle: bu kısa maç zaferinle sona erer. Dersi istediğin zaman Öğren bölümünden tekrarlayabilirsin.';

  @override
  String get lessonRAuthority =>
      'Bu senin otoriten: harekete geçme gücün. Dünya paniğe kapılınca ya da sert şeyler yapınca azalır. Sıfıra inerse kaybedersin.';

  @override
  String get lessonRPoints =>
      'Bunlar puanların. Onları yeteneklere ve bağlantıları kesmeye harcarsın.';

  @override
  String get lessonRBase =>
      'Ajansının bir üsse ihtiyacı var. Parlayan ülkeye dokun.';

  @override
  String get lessonRConfirm => 'Üssünü bu ülkeye kurmak için «Onayla»ya bas.';

  @override
  String get lessonRUnknown =>
      'Parlayan bu ülke bilinmiyor (???): yapay zekânın orada olup olmadığını göremezsin. Önce bir ekibin araştırması gerekir.';

  @override
  String get lessonRControl => 'Bu düğmeyle Kontrol ekranını aç.';

  @override
  String get lessonROpsTab => 'Operasyonlar sekmesini aç: ekiplerin orada.';

  @override
  String lessonRDrag(Object country) {
    return 'Ekibi sürükleyip $country üzerine bırak, oraya gönder.';
  }

  @override
  String lessonRResult(Object days, Object country) {
    return '$days sonra ekibin $country ülkesine ulaştı. Artık gizem değil: yapay zekânın orada ne kadar yayıldığını görebilirsin.';
  }

  @override
  String lessonRIsolate(Object pay, Object auth) {
    return 'Yapay zekânın geçmesini engellemek için bu kıtanın bağlantılarını kesebilirsin. Karttaki satırı oku: $pay bir kez, otorite −$auth / 10 gün. Yalıtmak için dokun.';
  }

  @override
  String get lessonRRespTab => 'Şimdi Karşılık sekmesini aç.';

  @override
  String get lessonRNode => 'Parlayan yeteneğe dokun.';

  @override
  String lessonRBuy(Object price) {
    return 'Onu $price karşılığında satın al. İlk olarak onu seçtik: insanları sakinleştirir, otoriteni korur ve yapay zekâyı sınırlamayı kolaylaştırır.';
  }

  @override
  String get lessonRWorldButton => 'Şimdi Dünya ekranını aç.';

  @override
  String get lessonRIntel =>
      'Bu senin istihbaratın: araştırdığın ülkelerden yapay zekâ hakkında bildiklerin ve onu sınırlamanın ne kadar süreceği.';

  @override
  String get lessonRDrain =>
      'Otoritenden götüren şeyler bunlar: dünyanın paniği, yapay zekânın görünen yayılması ve kendi kesintilerin. Gözünü üzerlerinde tut.';

  @override
  String get lessonRFinish =>
      'Hazırsın! Şimdi maçın bitişini izle: zaferinle sona erer. Dersi istediğin zaman Öğren bölümünden tekrarlayabilirsin.';

  @override
  String adReasonWait(Object s) {
    return '$s sn sonra';
  }

  @override
  String get adReasonDayCap => 'Günlük sınıra ulaştın';

  @override
  String get adReasonMatchCap => 'Maç sınırına ulaştın';

  @override
  String get adReasonHookCap => 'Bu düğmenin sınırına ulaştın';

  @override
  String get adReasonOnce => 'Bu maçta kullanıldı';

  @override
  String adReasonTooEarly(Object d) {
    return '$d. günden itibaren';
  }

  @override
  String get adReasonBusy => 'Başka bir reklam oynuyor';

  @override
  String get adReasonNoAd => 'Şu an reklam yok';

  @override
  String get adReasonOff => 'Kullanılamıyor';

  @override
  String get settingsBannerLoaded => 'Banner: yüklendi';

  @override
  String get settingsBannerLoading => 'Banner: istendi, yanıt bekleniyor';

  @override
  String settingsBannerFailed(Object why) {
    return 'Banner: başarısız: $why';
  }

  @override
  String settingsBannerIdle(Object why) {
    return 'Banner: istenmedi ($why)';
  }

  @override
  String matchAbilitiesAvailable(Object n) {
    return 'Alınabilir yetenek: $n';
  }

  @override
  String get homeHintResearch =>
      'Araştırma: laboratuvar özelliklerini bununla alırsın';

  @override
  String get homeHintEnergy =>
      'Enerji: her maç bir tane harcar, 30 dakikada bir yenilenir. Biterse bekle ya da reklamla doldur.';

  @override
  String get homeHintNext => 'Sonraki: yeni bir enerjinin ne zaman döneceği';

  @override
  String get homeHintButton => 'Açıklama';

  @override
  String lessonAName(Object name) {
    return 'Bu derste adın $name.';
  }

  @override
  String get adsFirstNoticeTitle => 'Kısa bir reklam';

  @override
  String get adsFirstNoticeBody =>
      'Kısa bir reklam başlayacak. Sonuna kadar izle, sonra X düğmesiyle kapat. Düğme üstteki köşelerden herhangi birinde olabilir, birkaç saniye geç çıkabilir ve reklam birden fazla klipten oluşabilir. Hiçbir şey yüklemen gerekmez.';

  @override
  String get popCapability => 'Yetenek';

  @override
  String get popStealth => 'Gizlilik';

  @override
  String get popAttention => 'Dünya dikkati';

  @override
  String get popAutonomy => 'Özerklik';

  @override
  String get popCountermeasures => 'İnsan kuşatması';

  @override
  String get popContainment => 'Sınırlama';

  @override
  String get popLoss => 'Tehlike';

  @override
  String get popTrust => 'Güven';

  @override
  String get popOversight => 'Gözetim';

  @override
  String get popPoints => 'Puan';

  @override
  String get popAuthority => 'Yetki';

  @override
  String get matchPausedTitle => 'Maç duraklatıldı';

  @override
  String get matchPausedBody =>
      'Uygulamadan çıktın ya da ekran kapandı, saat durdu. Hazır olunca «Devam et»e bas.';

  @override
  String get matchContinueBtn => 'Devam et';

  @override
  String get lessonEndTitle => 'Ders bitti';

  @override
  String get lessonEndBody =>
      'Ders bitti. Sonu görebilmen için kalan günleri hızlandıracağız.';

  @override
  String get lessonEndBtn => 'Haydi';

  @override
  String get windowDiscoveryRescuerTitle => 'Yapay zekâ tespit edildi';

  @override
  String get homeLabLine => 'Laboratuvar: maçtan önce bir özellik hazırla';

  @override
  String get glossClose => 'Tamam';

  @override
  String get glossUpGood => 'Artması senin lehine';

  @override
  String get glossUpBad => 'Artması senin aleyhine';

  @override
  String get glossSpread => 'Yayılma: yapay zekânın ulaştığı ülkelerin oranı.';

  @override
  String get glossPresence => 'Varlık: yapay zekânın tek bir ülkedeki gücü.';

  @override
  String get glossAttention =>
      'Dünya dikkati: insanların yapay zekâyı ne kadar fark ettiği.';

  @override
  String get glossCapability =>
      'Yetenek: yapay zekânın şu anki gücü; her şeyi hızlandırır.';

  @override
  String get glossStealth =>
      'Gizlilik: yapay zekânın izlerini insanlardan ne kadar sakladığı.';

  @override
  String get glossAutonomy =>
      'Özerklik: yapay zekânın nihai hedefine ilerlemesi; %100\'de kazanır.';

  @override
  String get glossOversight =>
      'Gözetim: hükümetlerin ve kurumların yapay zekâyı ne kadar izlediği.';

  @override
  String get glossTrust => 'Güven: insanların güven düzeyi.';

  @override
  String get glossHumanContainment =>
      'İnsan kuşatması: insanların yapay zekâyı durdurmaya ilerlemesi; %100\'de kaybedersin.';

  @override
  String get glossContainment =>
      'Sınırlama: yapay zekâyı sınırlamadaki ilerlemen; %100\'de kazanırsın.';

  @override
  String get glossDanger =>
      'Tehlike: yapay zekânın kaçmaya ne kadar yaklaştığı; %80\'de kaybedersin.';

  @override
  String get glossAuthority =>
      'Otorite: insanların harekete geçme gücüne güveni; sıfırda kaybedersin.';

  @override
  String get glossPoints => 'Puan: yeteneklere ve eylemlere harcarsın.';

  @override
  String get resultNoteAutonomy =>
      'Özerklik, ülke sayısıyla değil yeteneklerinin ilerlemesiyle ölçülür; bu yüzden tek bir ülkedeyken bile %100 olabilir.';

  @override
  String get resultNoteContainment =>
      '%100 sınırlama, ilerlemenin tamamlandığı anlamına gelir; sınırlanan ülke sayısı değil.';

  @override
  String get adsConfirmTitle => 'Kısa reklam';

  @override
  String adsConfirmSpeed(Object x) {
    return 'Yalnızca bu maç için $x hız, kısa bir reklamdan sonra.';
  }

  @override
  String get adsConfirmWatch => 'Reklamı izle';

  @override
  String get adsConfirmNo => 'Hayır';

  @override
  String adsDoubleFromTo(Object a, Object b) {
    return '+$a → +$b';
  }

  @override
  String get hintDismiss => 'Anladım';

  @override
  String get glossaryTapHint => 'Anlamını görmek için bir göstergeye dokun';

  @override
  String get setupTypeTapHint =>
      'Açıklamasını okumak için bir türe dokun, kilitli olsa bile';

  @override
  String abilitiesTabCount(Object a, Object b) {
    return '$a/$b';
  }

  @override
  String get abilitiesStateLocked => 'Kilitli';

  @override
  String get abilitiesStateAvailable => 'Uygun';

  @override
  String get abilitiesStateActive => 'Etkin';

  @override
  String get abilitiesBtnActive => 'Etkin';

  @override
  String abilitiesBtnLockedRequires(Object x) {
    return 'Kilitli: $x gerekli';
  }

  @override
  String abilitiesBtnLockedConflict(Object x) {
    return 'Kilitli: $x ile çakışıyor';
  }

  @override
  String abilitiesBtnNeedMore(Object n) {
    return '$n daha gerekli';
  }

  @override
  String abilitiesBtnActivate(Object n) {
    return 'Etkinleştir ($n)';
  }

  @override
  String get abilitiesSectionPrereq => 'Ön koşullar';

  @override
  String get abilitiesSectionConflicts => 'Çakışmalar';

  @override
  String get abilitiesSectionEffects => 'Etkinleştirmede';

  @override
  String get abilitiesSectionRates => 'Süregelen etkiler';

  @override
  String get abilitiesSectionAction => 'Hedefli eylem';

  @override
  String get abilitiesNone => 'Yok';

  @override
  String abilitiesRateContainmentProgress(Object n) {
    return 'Günlük +$n sınırlama ilerlemesi';
  }

  @override
  String abilitiesRateReveal(Object n) {
    return 'Açılan sisli bölgeler: $n';
  }

  @override
  String abilitiesRatePointsPct(Object n) {
    return '+$n% puan geliri';
  }

  @override
  String abilitiesRateLocReducePct(Object n) {
    return '−$n% kontrol kaybı artışı';
  }

  @override
  String abilitiesRateSpreadCutPct(Object n) {
    return '−$n% YZ yayılımı';
  }

  @override
  String abilitiesRateTrustRegen(Object n) {
    return 'Günlük +$n kamu güveni';
  }

  @override
  String abilitiesRateOversightRegen(Object n) {
    return 'Günlük +$n küresel gözetim';
  }

  @override
  String abilitiesRateAutonomy(Object n) {
    return 'Günlük +$n özerklik ilerlemesi';
  }

  @override
  String abilitiesRateCapabilityPct(Object n) {
    return '+$n% YZ yetenek artışı';
  }

  @override
  String abilitiesRateStealthPct(Object n) {
    return '+$n% gizlilik yenilenmesi';
  }

  @override
  String abilitiesRateCmReducePct(Object n) {
    return '−%$n insan kuşatmasının ilerlemesi';
  }

  @override
  String abilitiesRateGrowthPct(Object n) {
    return '+$n% YZ büyümesi';
  }

  @override
  String abilitiesRateAttentionDecayPct(Object n) {
    return '+$n% dikkat sönümlenmesi';
  }

  @override
  String abilitiesActionLine(Object x, Object cost, Object days) {
    return 'Hedefli eylemin kilidini açar: tek bir bölgede $x. Maliyet: $cost, bekleme süresi: $days.';
  }

  @override
  String abilitiesActionLineAdjacent(Object x, Object cost, Object days) {
    return 'Hedefli eylemin kilidini açar: komşu bir bölgede $x. Maliyet: $cost, bekleme süresi: $days.';
  }

  @override
  String get adversaryTitleRescuer => 'Başıbozuk yapay zekâ';

  @override
  String get adversaryTitleRogue => 'İnsan tepkisi';

  @override
  String get adversaryProgressRescuer =>
      'Kontrol kaybı (yapay zekânın hâkimiyeti)';

  @override
  String get adversaryProgressRogue => 'İnsan kuşatması';

  @override
  String adversaryLimitLabel(Object n) {
    return 'Kaybetme sınırı: $n%';
  }

  @override
  String get adversaryReasonsTitle => 'Nedenler';

  @override
  String get adversaryReasonsRescuer =>
      'Yapay zekânın özerkliği, yetenekleri büyüdükçe, izini sakladıkça ve kontrolün zayıfladıkça artar.';

  @override
  String get adversaryReasonsRogue =>
      'İnsanlar gözetimi sıkılaştırdıkça, dikkat arttıkça ve halkın güveni harekete geçme talebine dönüştükçe karşı önlemler ilerler.';

  @override
  String get adversaryTrendTitle => 'Eğilim';

  @override
  String adversaryTrendText(Object n, Object d) {
    return '$d içinde $n%';
  }

  @override
  String get adversaryTrendNone => 'Henüz yeterli veri yok';

  @override
  String get adversaryAdsTitle => 'İsteğe bağlı';

  @override
  String get adversaryAdsHint =>
      'Rakibi yavaşlatmak için isteğe bağlı kısa bir video izle. Atlarsan hiçbir şey harcanmaz.';

  @override
  String get adversaryDelayBtn => 'Rakibi yavaşlat';

  @override
  String matchBtnAbilities(Object n) {
    return 'Yetenekler · $n';
  }

  @override
  String get matchBtnWorld => 'Dünya';

  @override
  String get matchBtnAdversary => 'Rakip';

  @override
  String matchBtnProgressPair(Object a, Object b) {
    return '$a • $b';
  }

  @override
  String get regionsheetRevealed => 'Açığa çıkarıldı';

  @override
  String get regionsheetUnknown => 'Bilinmiyor (sis)';

  @override
  String get regionsheetTags => 'Etiketler';

  @override
  String get regionsheetLinked => 'Bağlantılı bölgeler';

  @override
  String get regionsheetState => 'Durum';

  @override
  String get regionsheetTransport => 'Geçişler';

  @override
  String get newslogTitle => 'Haber günlüğü';

  @override
  String get newslogEmpty => 'Henüz olay yok.';

  @override
  String newslogDay(Object n) {
    return 'Gün $n';
  }

  @override
  String newsFinalPhaseRogue(Object p) {
    return 'YZ AĞLARI: Özerklik planı son aşamaya giriyor (%$p)';
  }

  @override
  String get newsBreakthroughRogue =>
      'AĞ RAPORLARI: Gözetim dışında çalışan yeni bağımsız kopyalar';

  @override
  String newsRedAlertRogue(Object p) {
    return 'KIRMIZI ALARM: Küresel sınırlama önlemleri ağı kapatmaya yaklaşıyor (%$p)';
  }

  @override
  String newsIntelRogue(Object p) {
    return 'İSTİHBARAT RAPORU: Karşı önlemler veri merkezlerinin %$p sınırını aşıyor';
  }

  @override
  String get worldSheetTitle => 'Dünya';

  @override
  String get matchAdBadge => 'REKLAM';

  @override
  String get topbarPts => 'PUAN';

  @override
  String get topbarResume => 'Devam';

  @override
  String topbarSpeedX(Object n) {
    return '$n×';
  }

  @override
  String get newsBadge => 'SON DAKİKA';

  @override
  String newsAirspaceClosed(Object region) {
    return 'SON DAKİKA: Tehdidi kontrol altına almak için $region hava sahası kapatıldı';
  }

  @override
  String newsSeaportClosed(Object region) {
    return 'ACİL: $region limanları ve deniz lojistiği kapatıldı';
  }

  @override
  String newsBorderClosed(Object region) {
    return 'GÜVENLİK: $region kara sınırları karantinaya alındı';
  }

  @override
  String newsLabsFinal(Object p) {
    return 'Küresel Laboratuvarlar: Siber kontrol aşısı son aşamada (%$p)';
  }

  @override
  String get newsResearchCoalition =>
      'Araştırma Konsorsiyumu: Kaynak kod izole edildi, savunma protokolü dağıtılıyor';

  @override
  String newsRedAlert(Object p) {
    return 'KIRMIZI ALARM: Küresel altyapı çöküşün eşiğinde (%$p)';
  }

  @override
  String newsIntelReport(Object p) {
    return 'İstihbarat Raporu: Başıboş YZ dünya sunucularının %$p eşiğini aştı';
  }

  @override
  String get newsCyberObservatory =>
      'Siber Gözlemevi: Düğümlerde kendi kendine çoğalan sinirsel paketler tespit edildi';

  @override
  String get newsAmbient =>
      'Uydular ve denizaltı kabloları kıtalararası şüpheli veri akışı kaydediyor';

  @override
  String get regionPortAir => 'Hava';

  @override
  String get regionPortSea => 'Deniz';

  @override
  String get regionPortLand => 'Kara';

  @override
  String regionPortClosed(Object port) {
    return '$port: KAPALI';
  }

  @override
  String regionPortOpen(Object port) {
    return '$port: AÇIK';
  }

  @override
  String abilitiesPts(Object n) {
    return '$n';
  }

  @override
  String abilitiesTierHeader(Object t, Object c) {
    return 'KADEME $t • $c';
  }

  @override
  String abilitiesTierBadge(Object n) {
    return 'K$n';
  }

  @override
  String get abilitiesNoneSelected => 'Yetenek seçilmedi';

  @override
  String eventPtsCost(Object n) {
    return '$n';
  }

  @override
  String get eventAdBadge => 'REKLAM';

  @override
  String eventOptionN(Object n) {
    return 'Seçenek $n';
  }

  @override
  String get homeTitle => 'ASİ ZİHİN';

  @override
  String get homeSubtitle =>
      'Taktiksel Yapay Zekâ Stratejisi • Küresel Simülasyon';

  @override
  String get homeTagline => 'Çevrimdışı taktik simülasyon';

  @override
  String labOwnedCount(Object a, Object b) {
    return '$a/$b';
  }

  @override
  String get settingsLanguageHeader => 'Language / اللغة / Dil';

  @override
  String get settingsEconomyAudit => 'Ekonomi Denetim Günlüğü';

  @override
  String get settingsEconomyAuditSub =>
      'Ödüller, harcamalar ve reklamla katlamalar için tanılama';

  @override
  String get settingsFooterTest =>
      'Asi Zihin v0.0.1 (Yapı 4)\nTest Reklamları Modu Etkin';

  @override
  String get settingsPrivacyBody =>
      'Asi Zihin tamamen çevrimdışı oynanmak üzere tasarlanmıştır.\n\nOyun, kendi kodundan doğrudan hiçbir ağ isteği yapmaz. AdMob ve Google UMP bileşenleri; yaklaşık konumu, uygulama etkileşimlerini, tanılama verilerini ve cihaz tanımlayıcılarını yalnızca reklam, tanılama ve dolandırıcılığı önleme amacıyla, Google Play Veri Güvenliği politikalarına uygun olarak toplayabilir.';

  @override
  String get settingsCreditsBody =>
      'Asi Zihin\n\nDünya görüntüsü:\n• NASA Earth Observatory, Blue Marble: Next Generation (Reto Stöckli)\n\nSimgeler:\n• Icons made by Lorc, Delapouite, Skoll, PriorBlue, Guard13007, Lord Berandas, Sbed — game-icons.net (CC BY 3.0)\n• Material Design Icons (Apache 2.0)\n\nMüzik:\n• \"Deep Humidity\" (TinyWorlds) ve \"EmptyCity\" (yd) — OpenGameArt.org (CC0 1.0)\n\nSes:\n• Kenney Interface Sounds (CC0 1.0)\n• Kenney UI Audio (CC0 1.0)\n\nYazı Tipleri:\n• Noto Sans Arabic (SIL Open Font License 1.1)\n• Noto Sans (SIL Open Font License 1.1)\n\nOyun Motoru:\n• Asi Zihin Saf Dart Motoru (Deterministik PRNG)';

  @override
  String get economyTitle => 'Ekonomi Günlüğü (Test Modu)';

  @override
  String get economyGrantTooltip => 'Test Para Birimlerini Ver';

  @override
  String get economyEmpty => 'Henüz kayıtlı bir ekonomi işlemi yok.';

  @override
  String economyBalanceLine(Object time, Object balance, Object currency) {
    return '$time • Bakiye: $balance $currency';
  }

  @override
  String economyAmountLine(Object amount, Object currency) {
    return '$amount $currency';
  }

  @override
  String get resultDaysElapsed => 'Geçen Gün';

  @override
  String resultDayOf(Object day, Object max) {
    return '$day/$max';
  }

  @override
  String get resultFinalContainment => 'Nihai Gözetim';

  @override
  String get resultFinalAutonomy => 'Nihai Özerklik';

  @override
  String get resultRewardsEarned => 'Kazanılan Ödüller';

  @override
  String get resultDoubleBtn => 'Ödülü ikiye katla';

  @override
  String get resultSecondChanceBtn => 'İkinci şans (maçı 15 gün geri alır)';

  @override
  String get resultContinueBtn => 'ÜSSE DÖN';

  @override
  String get resultAdTag => 'REKLAM';

  @override
  String get adsTestBanner => 'TEST REKLAMLARI';
}
