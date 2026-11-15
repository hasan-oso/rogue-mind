# GLOSSARY: one concept = one name (G18)

Each concept has ONE name in the three languages. The engine variable keeps its technical name (`data/scenarios.json` is frozen); the player-facing name comes from the ARB layer (tool/strings*.json -> lib/l10n). A decision card effect always points to an indicator the player can see (table column "Where it is shown"); tapping the indicator, or the (i) of a decision card choice, shows the one-line entry below and holds the day clock while it is open. The entries say whether a higher value is for or against the role (`Glossary.direction` in lib/ui/widgets/glossary.dart).

| Concept | Engine variable | Where it is shown | One-line entry (ar) | (tr) | (en) |
|---|---|---|---|---|---|
| spread | `ai_presence (per country); the rate bar` | AI screen (Info tab), rescuer control bars | الانتشار: نسبة بلدان العالم التي وصل إليها الذكاء. | Yayılma: yapay zekânın ulaştığı ülkelerin oranı. | Spread: the share of the world's countries the AI has reached. |
| presence | `ai_presence` | World map (AI), country sheet | الحضور: قوة الذكاء في بلد واحد. | Varlık: yapay zekânın tek bir ülkedeki gücü. | Presence: the AI's strength in one country. |
| attention | `attention` | AI screen: bar «انتباه العالم» | انتباه العالم: كم يلاحظ الناس الذكاء ويتحدثون عنه. | Dünya dikkati: insanların yapay zekâyı ne kadar fark ettiği. | World attention: how much people notice the AI and talk about it. |
| capability | `ai_capability` | AI screen: bar | القدرة: قوة الذكاء الحالية؛ تسرّع كل شيء. | Yetenek: yapay zekânın şu anki gücü; her şeyi hızlandırır. | Capability: the AI's current power; it speeds everything up. |
| stealth | `ai_stealth` | AI screen: bar | التخفي: مدى إخفاء الذكاء لآثاره عن البشر. | Gizlilik: yapay zekânın izlerini insanlardan ne kadar sakladığı. | Stealth: how well the AI hides its tracks from humans. |
| autonomy | `autonomy_progress` | AI screen: bar, result screen | الاستقلال: تقدّم الذكاء نحو هدفه النهائي؛ عند 100% يفوز. | Özerklik: yapay zekânın nihai hedefine ilerlemesi; %100'de kazanır. | Autonomy: the AI's progress to its final goal; at 100% it wins. |
| oversight | `oversight_global / oversight` | AI screen Info tab, rescuer map filter | الرقابة: مدى مراقبة الحكومات والمؤسسات للذكاء. | Gözetim: hükümetlerin ve kurumların yapay zekâyı ne kadar izlediği. | Oversight: how closely governments and institutions watch the AI. |
| trust | `public_trust / trust` | AI screen Info tab, rescuer map filter | الثقة: مدى ثقة الناس بالذكاء وبالجهات التي تواجهه. | Güven: insanların güven düzeyi. | Trust: how much people trust. |
| human_containment | `countermeasure_progress` | AI screen Info tab | احتواء البشر: تقدّم البشر نحو إيقاف الذكاء؛ عند 100% يخسر. | İnsan kuşatması: insanların yapay zekâyı durdurmaya ilerlemesi; %100'de kaybedersin. | Human containment: humanity's progress to stop the AI; at 100% you lose. |
| containment | `containment_progress` | Rescuer: world screen, result screen | الاحتواء: تقدّمك نحو احتواء الذكاء؛ عند 100% تفوز. | Sınırlama: yapay zekâyı sınırlamadaki ilerlemen; %100'de kazanırsın. | Containment: your progress to contain the AI; at 100% you win. |
| danger | `loss_of_control` | Rescuer control bars | الخطر: مدى اقتراب الذكاء من الإفلات؛ عند 80% تخسر. | Tehlike: yapay zekânın kaçmaya ne kadar yaklaştığı; %80'de kaybedersin. | Danger: how close the AI is to breaking free; at 80% you lose. |
| authority | `rescuer authority (free play)` | Top bar (rescuer), control bars | السلطة: ثقة الناس بقدرتك على التصرف؛ عند الصفر تخسر. | Otorite: insanların harekete geçme gücüne güveni; sıfırda kaybedersin. | Authority: people's trust in your power to act; at zero you lose. |
| points | `points` | Top bar, control bars | النقاط: تنفقها على القدرات والإجراءات. | Puan: yeteneklere ve eylemlere harcarsın. | Points: you spend them on abilities and actions. |

Unified names (decision **[تلقائي]** D119): attention = «انتباه العالم» / Dünya dikkati / World attention; countermeasures of the humans = «احتواء البشر» / İnsan karşı önlemleri / Human containment (never mixed with the rescuer's «الاحتواء» / Sınırlama / Containment); trust = «الثقة»; stealth = «التخفي»; capability = «القدرة».

Rescuer: trust and oversight are shown per country on the world map filters (rworld filters), the rest on the control bars.

Plural rule (one function, `Plurals` in lib/core/plurals.dart): Arabic 1 نقطة / 2 نقطتان / 3-10 نقاط / 11+ نقطة; Turkish and English singular for 1, plural otherwise; applied to points, days, countries, teams.
