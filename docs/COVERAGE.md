# دليل التغطية | V2.0.1 ثم أرشيف

## V2.0.1 · 24 ديسمبر 2026

| النظام | الكود | الاختبار | الحالة |
|---|---|---|---|
| تثبيت HP الكائنات وصلاحية الحفظ | `src/Ecosystem.gd` `src/Save.gd` | `tests/hotfix_v201.gd` | مغطى headless |
| ديدان المطر المحصودة أثناء الزخّة | `src/Ecosystem.gd` | `tests/hotfix_v201.gd` | مغطى headless |
| جمع أجزاء دعائم GLB المركّبة | `src/ModelLib.gd` `src/BiomeDressing.gd` | `tests/hotfix_v201.gd` | مغطى headless |
| بيانات الإصدار 2.0.1 / 211 | `project.godot` `export_presets.cfg` | `tests/release_readiness.gd` | مغطى headless |

## V2.3 · 23 ديسمبر 2026

| النظام | الكود | الاختبار | الحالة |
|---|---|---|---|
| تغطية أرضية MultiMesh ومسارات عاملات | `src/BiomeDressing.gd` | `tests/living_world_v23.gd` | مغطى headless |
| نظام الكائنات والسلوك المستقل | `src/Ecosystem.gd` `src/EcosystemView.gd` | `tests/living_world_v23.gd` | مغطى headless |
| مغامرات المعالم الأربعة والمكافآت الدائمة | `src/Landmarks.gd` | `tests/landmarks.gd` `tests/living_world_v23.gd` | مغطى headless |
| حملة المستعمرة والمكافآت اليومية | `src/Campaign.gd` `src/Hud.gd` | `tests/living_world_v23.gd` `tests/hud_check.gd` | مغطى headless/X11 |
| أحداث غير متوقعة وإشارات الزعماء | `src/WorldEvents.gd` `src/Phase4View.gd` | `tests/living_world_v23.gd` `tests/world_events.gd` | مغطى headless |
| بيانات الإصدار 2.0.0 / 210 | `project.godot` `export_presets.cfg` | `tests/release_readiness.gd` | مغطى headless |
| توافق schema 3 | `Save.gd` مفتاح `ecosystem` | `legacy.gd` | يُعاد مع RUNBOOK |

## V2.2 · 23 ديسمبر 2026

| النظام | الكود | الاختبار | الحالة |
|---|---|---|---|
| نماذج glTF من Blender للمعالم والنمل والكائنات والدعائم | `scripts/blender_models/` `assets/models/` `src/ModelLib.gd` وعروض المعالم والزعماء والكائنات والمستنقع والغابة والجرف والصحراء | `tests/models_glb.gd` | مغطى headless للاستيراد والمثلثات وربط العروض؛ خط Blender يُعاد يدويًا |
| بيانات الإصدار 2.0.0-dev.2 / 202 | `project.godot` `export_presets.cfg` | `tests/release_readiness.gd` | مغطى headless |
| توافق schema 3 | `Save.gd` | `legacy.gd` | يُعاد مع RUNBOOK |

## V2.1 · 23 ديسمبر 2026

| النظام | الكود | الاختبار | الحالة |
|---|---|---|---|
| كاميرا السطح والتصادم مع المعالم والزعماء | `src/CamSolve.gd` `src/Main.gd` | `tests/camera_clear.gd` | مغطى headless |
| حمولة الفك وخامات PBR وماء الفيضان وميزانية العشب | `src/Critter.gd` `src/MacroTex.gd` `assets/textures/` `src/Phase4View.gd` `src/Meadow.gd` | `tests/studio_v21.gd` | مغطى headless |
| دفتر بلا تداخل أزرار عند 1280×720 و1080×2400 | `src/Hud.gd` | `tests/hud_check.gd` | مغطى X11 |
| بيانات الإصدار 2.0.0-dev.1 / 201 | `project.godot` `export_presets.cfg` | `tests/release_readiness.gd` | مغطى headless |
| توافق schema 3 | `Save.gd` | `legacy.gd` | يُعاد مع RUNBOOK |

## Phase 5 · 23 ديسمبر 2026

| النظام | الكود | الاختبار | الحالة |
|---|---|---|---|
| ميزانية الجودة والسقوف والمسافات | `src/MacroLook.gd` `src/Main.gd` والعروض | `tests/macro_look.gd` `tests/release_readiness.gd` | مغطى headless |
| سقف FPS والجودة الديناميكية | `src/Main.gd` `src/Hud.gd` | `tests/release_readiness.gd` | مغطى headless |
| زر الرجوع والإيقاف/الاستئناف | `src/Main.gd` | `tests/release_readiness.gd` `tests/scene.gd` | مغطى headless |
| بيانات الإصدار 1.0.0 / 150 وإعدادات التصدير | `project.godot` `export_presets.cfg` `scripts/build_android_apk.sh` | `tests/release_readiness.gd` | الإعدادات مغطاة headless؛ فحص APK والمحاذاة يتطلبان RUNBOOK |
| توافق schema 3 | `Save.gd` `fps_cap` `dyn_quality` | `legacy.gd` | يُعاد مع RUNBOOK |

## Phase 4 · 23 ديسمبر 2026

| النظام | الكود | الاختبار | الحالة |
|---|---|---|---|
| زعيما السرعوف السحلبي وضفدع البركة | `src/Bosses.gd` | `tests/bosses.gd` | مغطى headless |
| حرب الأقاليم والدوريات والقوافل والغارات | `src/Territory.gd` | `tests/territory_wars.gd` | مغطى headless |
| الطقس والفيضان وطوف النمل وأحداث الخرطوم/الجزّازة | `src/WorldEvents.gd` | `tests/world_events.gd` | مغطى headless |
| عرض الزعماء والقطاعات والمطر والطوف | `src/Phase4View.gd` | — | عرض فقط؛ غير مغطى headless |
| توافق schema 3 | `Save.gd` مفاتيح `bosses` و`territory` و`world_events` | `legacy.gd` | يُعاد مع RUNBOOK |

## Phase 3 · 23 ديسمبر 2026

| النظام | الكود | الاختبار | الحالة |
|---|---|---|---|
| بعثة مخاطرة/مكافأة، إيداع، مخفر إمداد، فقدان جزئي | `src/Expedition.gd` | `tests/expedition.gd` | مغطى headless |
| طفرات الفك/الحمض/المخالب وطوائف السرب | `src/Mutations.gd` | `tests/mutations.gd` | مغطى headless |
| غرف العش والإنتاج ونبضات العاملات | `src/ColonyRooms.gd` | `tests/colony_rooms.gd` | مغطى headless |
| عرض غرف العش والمخافر ورذاذ الحمض | `src/ColonyView.gd` | — | عرض فقط؛ غير مغطى headless |
| توافق schema 3 | `Save.gd` مفاتيح `expedition` و`mutations` و`colony_rooms` | `legacy.gd` | يُعاد مع RUNBOOK |

## Phase 2 · 23 ديسمبر 2026

| النظام | الكود | الاختبار | الحالة |
|---|---|---|---|
| خامات PBR وشيدرز الجودة الثلاث | `src/MacroTex.gd` `src/MacroLook.gd` والشيدرز | `tests/macro_look.gd` | مغطى headless |
| المعالم البشرية الأربعة | `src/Landmarks.gd` `src/LandmarkView.gd` | `tests/landmarks.gd` | مغطى headless |
| التسلق وجسر الورقة والمجثم والنفق | `src/Vertical.gd` `src/VerticalView.gd` | `tests/vertical.gd` | مغطى headless |
| توافق schema 3 | `Save.gd` مفاتيح `landmarks` و`vertical` | `legacy.gd` | يُعاد مع RUNBOOK |

## Phase 1 · 23 ديسمبر 2026

| النظام | الكود | الاختبار | الحالة |
|---|---|---|---|
| تحكم السرب Attack/Carry/Rally والمساعدة التلقائية | `src/Squad.gd`، أزرار `Hud.gd` | `tests/squad.gd` | مغطى headless |
| العنكبوت القافز وحالات الذكاء والغنيمة | `src/JumpingSpider.gd` | `tests/jumping_spider.gd` | مغطى headless |
| الخنفساء القرنبية: إطعام/تحالف/شحنة | `src/RhinoBeetle.gd` | `tests/rhino_beetle.gd` | مغطى headless |
| قطعان المنّ: رعاية/حصاد/دفاع | `src/AphidHerd.gd` | `tests/aphid_herd.gd` | مغطى headless |
| سلسلة غذائية واستدراج الدبور على دورية الحمر | `src/FoodChain.gd` | `tests/food_chain.gd` | مغطى headless |
| الليل: عدوان، غنائم، يراعات | `src/NightCycle.gd` | `tests/night_ecology.gd`، `tests/night_cycle.gd` | مغطى headless |
| توافق schema 3 | `Save.gd` `fill_missing` / مفاتيح `squad` وecology | `legacy.gd`، `s5_integration.gd` | مغطى |

الفجوات: لمس الهاتف الحقيقي، قراءة الرسوم النهائية، وFPS على ARM64 غير مثبتة باختبارات headless.

---

# دليل التغطية عند استلام 08A | 6 مناطق

هذه خريطة للرجوع إلى المواضع في `6e5b4e9` قبل تعديلات 08B. مصدر الترقيم جداول 0.4 في BUILD_STATUS.md وتعليقات الكود. وثيقة التصميم التفصيلية غير مرفقة. «مغطى» تعني أن اختبارًا لمس المسار المحدد، ولا تضمن جودة التجربة أو مطابقة الوثيقة. أسماء سكربتات الاختبارات تحت tests/ وأسماء الأنظمة تحت src/. يرجع «آخر إصدار» في الجداول أدناه إلى فترة الاستلام. لتغطية الرسولة واللمس والترحيل الأحدث راجع [دليل التشغيل](RUNBOOK.md) و[حالة البناء](../BUILD_STATUS.md).

## 1. A01–A24

### الحديقة (A01–A04) · `World.gd` + `run_all.gd`

| ID | الكود | الاختبار | الحالة | الفجوة |
|---|---|---|---|---|
| A01 إنقاذ نوفا | `World.gd:184-185` (lure/cut)، `235-243` (free_scout)، `325-336`. المسار المتأخر: `Companion.gd` | `run_all.gd:44-58` (أربعة مسارات: cut وlure وpreempt وignored، والنتيجة والاعتماد دون تكرار بعد الاستعادة). `nova_return.gd` (38) و`nova_scene.gd` (6) و`companion.gd:20-25` | مغطى | BUILD_STATUS 0.3 يذكر نقص «إنقاذ الدورية والشهود» وعمق ذاكرة نوفا. لم أتحقق من حالة ذلك في الكود الحالي، ولا أستطيع الحكم دون المواصفة |
| A02 مصرف أو إخلاء | `World.gd:186,337-340` (drain)، `119-126` (depth)، `530-533` (إخلاء الممرضة بعد 12) | `run_all.gd:85` (open drain)، `run_all.gd:89` (unattended evacuation) | مغطى | لا طفو ولا دعامة في هذا الفرع (BUILD_STATUS 0.3). الدعامات والمصرف موجودة فقط في نفق 07D (`tunnel_supports.gd`) |
| A03 تقاسم أو عض | `World.gd:193,341-346` (split/take_cookie)، `381-385` (chomp)، `RedPact.gd`، `Council.gd` | تقاسم: `run_all.gd:95`. عض القطعة الأخيرة: `red_pact.gd:117-125`. أثره في البحيرة: `lagoon.gd:75`. بعد الاتفاق: `truce_journey.gd` (20) و`council.gd` (43) | مغطى | لا اختبار يقارن أثر العض الأول طويل المدى مع التقاسم عبر المناطق إلا غير مباشرًا: `house_test.gd:197-205` (تنازع A07 دون علاقة) و`Street.gd:68` |
| A04 كشف النقش | `World.gd:194-195,347-355` (unplug/align يمنحان `mark`) | `run_all.gd:62` (بعد كل مسار)، `run_all.gd:111` (المصرف الغربي) | جزئي | `align` يمنح `mark` بمجرد القرب من `CAP` (نصف قطر 1.35) دون اختبار محاذاة هندسية. «المحاذاة البصرية الدقيقة» غير مفحوصة (ولا يمكن فحصها دون الصور) |

### البيت (A05–A08) · `House.gd` + `house_test.gd` (129 PASS)

| ID | الكود | الاختبار | الحالة | الفجوة |
|---|---|---|---|---|
| A05 السجادة والمكنسة | `House.gd:200` (_vac)، `42` (sheltered)، `91` (h_tug) | ضرر المكنسة `house_test.gd:88`، المراوغة `93`، الاحتماء بالطية `97`، العبور في الهدوء `115`، دورات `119`، عقدة الخيط وتعطيل المكنسة `122-133` | مغطى | لا شيء مكتشف في الاختبار الآلي. المظهر (سطوع الثلاجة) مذكور في BUILD_STATUS كملاحظة بصرية دون دليل جديد هنا |
| A06 الخنفساء والعسل | `House.gd:253` (_beetle)، `127` (release) | `house_test.gd:135-169` (خيط `137`، طبقتان `144-149`، عودة الخنفساء `151`، فتحة التهوية `154`، لزوجة `157`، الحشد دون اعتماد `160`، الكشط `163-165`، العسل الصلب `169`) | مغطى | · |
| A07 تبادل الحائط | `House.gd:267` (_wall)، `h_mark` | `house_test.gd:174-205` (يتطلب الصبر `174`، التجارة `176-181`، الغطاء `187-192`، التنازع والعض `197-205`) | مغطى | · |
| A08 الصقيع والمروحة | `House.gd:282` (_field)، `h_wedge` و`h_flag` | `house_test.gd:211-233` (دورة المروحة، الضرر، المراوغة، الشفط)، `236-252` (الأرض البيضاء والآثار والخلية والوتد والعلم)، `80` (الوصول للخلية دون وتد) | مغطى | · |

### البحيرة (A09–A12) · `Lagoon.gd` + `Atlas.gd`

| ID | الكود | الاختبار | الحالة | الفجوة |
|---|---|---|---|---|
| A09 ورقة أو جذر | `Lagoon.gd:27-48` (ride/beckon)، `134` (convoy) | `lagoon.gd:30` (ركوب ورقة تتحرك)، `lagoon.gd:53` (مسار الجذر الضيق) | مغطى | لا تيارات حرة (BUILD_STATUS 0.3) |
| A10 الضفدع | `Lagoon.gd:84` (frog_step)، decoy `66-74` | `lagoon.gd:87-103` (إنذار بهدف ثابت `87`، إصابة واحدة `89`، تغيير الكمين بعد إخفاقين `99`، الطُعم `103`) | مغطى | · |
| A11 الجسر | `Lagoon.gd` (bridge_make)، `134-163` | `lagoon.gd:60-68` (جسر دائم، وصول القافلة، نسب الفضل للاعب)، `lagoon.gd:75` (مساعد غريب) | مغطى | «جسر من متطوعين» غير موجود (BUILD_STATUS 0.3) |
| A12 جرس أو صمام | `Atlas.gd:57-60,95-103`، `World.gd:119-126` (depth 0.08 جرس / 0.18 صمام / 0.38 دونهما)، `Depths.gd:326` (ري الفطر)، `Land.gd:545`، `Tunnel.gd:78`، `World.gd:491` | `atlas_world.gd:102-104`، `campaign.gd:357-369`، `journey.gd:53-74` (اختيار حصري مستمر، لا إخلاء كاذب، الصمام وحده يروي أثناء الغياب)، `frontier_scene.gd:67` (صوت chime) | مغطى | لا اختبار للمرئيات (`channel` في `Land.gd:545` لا يمسه سوى العرض) |

### الأعماق (A13–A16) · `Depths.gd` + `depths.gd` (54 PASS)

| ID | الكود | الاختبار | الحالة | الفجوة |
|---|---|---|---|---|
| A13 حفر الجدار | `Depths.gd:49-66,104-160` (excavate) | `depths.gd:59-65` (الصدى يكشف الصدع، منع الحفر المزدوج، حفر مستقل، الحجرة والدليل) | مغطى | الدعم/الانهيار خارج A13، يُغطّى بنفق 07D فقط |
| A14 مفترس الصوت | `Depths.gd:164-235` (noise/predator) | `depths.gd:76` (الضوء والرائحة وحدهما لا يجذبانه)، `92-94` (البذرة تعيد توجيهه، لا ضرر عن بُعد) | مغطى | «هجرة كاملة» غير موجودة |
| A15 الممرضة والأدلة | `Depths.gd:236-282` (nurse) | `depths.gd:70` (ربط الدليل)، `125-126` (تعبر الجذر المُصلَح وتفتح الحضنة، دون كشف حقائق عن بُعد) | مغطى | · |
| A16 تهوية المزرعة | `Depths.gd:284-343` (supply/step)، `326` | `depths.gd:144` (الفتحة المفتوحة أسرع في الجفاف)، `151` (المسدودة أسرع في المطر) | مغطى | تأثير الرياح البصري «جزئي» حسب BUILD_STATUS ولا يوجد اختبار له |

### الساحة (A17–A20) · `Yard.gd` + `yard_test.gd` (67 PASS)

| ID | الكود | الاختبار | الحالة | الفجوة |
|---|---|---|---|---|
| A17 ركوب العلبة | `Yard.gd:60-70` (can_pos)، `162-280` | `yard_test.gd:143-196` (تحذير السكان `143-145`، رفع العلبة الفارغة `147`، القبض `154-160`، حفظ أثناء الرفع `166-171`، مغادرة `174`، ارتجاج `180`، سحق `189`) | مغطى | · |
| A18 بقع الحرارة والشموس | `Yard.gd:46-57` (glint/hot_on/fly)، `sim 309` | `yard_test.gd:200-235` (حرق، ظل، ظل متحرك، الليل، إغماء `220`، ظل الذبابة `226`، ورقة القطع `228-232`) | مغطى | · |
| A19 الترس | `Yard.gd:79-116` (gear_phase/route) | `yard_test.gd:50-80` (العبور تحت الترس، حظر الدوران `55`، سحق `59`، رفع السن `61-63`، مادة الصراصير `67`، الفتحة `70`، التخريب والإصلاح `75-80`) | مغطى | · |
| A20 السوق والراتنج | `Yard.gd:407` (observe)، `trade` | `yard_test.gd:82-137` (مراقبة `82`، تجارة `86-88`، نصف سعر `92-95`، ألياف `103-112`، تتبّع التاجر `126`، المصدر منفردًا `128-130`، فيضان ينقل السوق `134`) | مغطى | · |

### الرصيف (A21–A24) · `Street.gd` + `street_test.gd` (123 PASS)

| ID | الكود | الاختبار | الحالة | الفجوة |
|---|---|---|---|---|
| A21 ورقة ظل أو نفق | `Street.gd:248` (caravan)، `158` (act) | `street_test.gd:89-109` (القافلة تنتظر الظل `92`، ورقة `93-100`، مسار الحافة `102-104`، قرار الكشافة دون اللاعب `107-109`) | مغطى | · |
| A22 جرس الدراجة | `Street.gd:138` (ring)، `337` (bird) | `street_test.gd:121-188` (إنذار الطائر `128`، ضربة واحدة `130`، التخفي تحت الدراجة `139`، المراوغة `148`، خسارة نملة `164`، ممر السلسلة `172-175`، الجرس `179-183`، الجرس الثالث `185`، التعوّد `188`) | مغطى | · |
| A23 القرابة والحضنة | `Street.gd:67-69` (warm)، `158-220` | `street_test.gd:189-210` (تبادل الرائحة `196`، دورية حذرة `202`، الهدية `206`، حمل الحضنة `207-209`) | مغطى | نقل الحضنة مقيّد بالرصيف (`st_discard` في `Atlas.gd:55` و`atlas_world.gd:109`) |
| A24 ربط المحطات | `Street.gd:273` (columns)، `221-235` (finish) | `street_test.gd:211-229` (مواجهة، ربط `218`، عبور `221`، قطع المطر `225`، رابط الملجأ `229`) | مغطى | · |

**ملخص A:** 24/24 لها كود واختبار آلي ناجح في اختبارات خط الأساس 08A، ما عدا ثغرات فرعية: A01 (نقص مذكور في BUILD_STATUS ولم يُتحقق منه)، A04 (المحاذاة)، A12 (المرئيات)، A16 (أثر الرياح). هذا يعني أن آلياتها موجودة ومُختبَرة منطقيًا، لا أنها مطابقة لمواصفة غير متاحة، ولا أنها مجرَّبة بشريًا أو على هاتف.

## 2. T01–T24 (معنى كل T كما يرد في BUILD_STATUS 0.4/0.3، لا من المواصفة الأصلية)

| ID | الدليل (كود / اختبار) | الحالة | الفجوة |
|---|---|---|---|
| T01 تشغيل دون شبكة | `export_presets.cfg:28-29` (internet=false)، `Save.gd`، `scene.gd:16-85` | جزئي | لا اختبار على هاتف، ولا فحص لوضع الطيران |
| T02 لمس متعدد وفقدان تركيز | `scene.gd:41` (مشي وعض واستشعار معًا)، `scene.gd:49` (إيقاف دون مدخلات عالقة)، `frontier_scene.gd:29`، `Main.gd:187-212` (FOCUS_OUT يحفظ، FOCUS_IN يستأنف) | جزئي | لمس محاكى فقط. لا هاتف |
| T03 مسارات بديلة | `run_all.gd:34,38` | مغطى | · |
| T04 فروع الإنقاذ | `run_all.gd:44-58` | مغطى | لا نظام ثقة كامل |
| T05 لا جمع قبل التقرير | `run_all.gd:67,74`، `test_brains.gd:75-90` (K1–K3) | مغطى | · |
| T06 انتشار المعلومة | `test_brains.gd:100,111,123` (X1 وX2 وD1) | جزئي | حجب الجدران والأخبار العابرة للطبقات غير مغطى (BUILD_STATUS) |
| T07 المطر والري | `run_all.gd:85`، `test_brains.gd:143,148` (F1 وF2)، `World.gd:119`، `tunnel_supports.gd` (64) | جزئي | دعامة/مسار النفق في 07D فقط (خارج الجذر) |
| T08 ضفدع يتعلم | `lagoon.gd:99` | جزئي | لا تمييز تفصيلي لمصدر كل خدعة |
| T09 نوفا والأوامر | `companion.gd:20-25`، `nova_return.gd` | جزئي | أوامر الممرضة العامة غير مغطاة |
| T10 حمل جماعي | `team_carry.gd:60-160` (77 PASS)، `wild_hunter.gd:223`، `Brains.gd:171-175` (owned)، `TeamCarry.gd:2` | جزئي | مهمة حمل واحدة (التوتة). `economy.gd` (104) يضيف طاقم الحديقة، لا تعميمًا على كل الموارد |
| T11 الكاميرا والحجب | `frontier_scene.gd:47`، `Main.gd:448` (obstructed) | جزئي | الحجب تقريبي، لا تغطية لكل عائق (BUILD_STATUS) |
| T12 الغياب | `run_all.gd:101-104` (0 و28800 و259200 و2592000)، `depths.gd:193`، `Away.gd` | مغطى | محاكاة تقريبية لا تطابق كل إطار حي (BUILD_STATUS) |
| T13 غياب مجزأ وحفظ | `depths.gd:190`، `council.gd` (split absence)، `storm_fall.gd:37`، `nursery.gd:56`، `truce_journey.gd` | مغطى | لا اختبار قتل عملية فعليًا |
| T14 حفظ ونسخ احتياطي | `run_all.gd:106,116-123`، `nursery.gd:40`، `Save.gd` | مغطى | لا ملف حفظ شخصي أو قتل العملية على هاتف |
| T15 بذور متعددة | `storm_fall.gd:20` (البذرة تغيّر موقع وتوقيت الثمرة)، `Main.gd:148` (بذرة عشوائية لكل فتحة جديدة، والتعليق: «يتغير جدول الأحداث فقط») | جزئي | تتغير جداول العاصفة وبعض التوزيع الشكلي (`Land.gd:125-134`)، لا الجغرافيا. لا اختبار يقارن عالمين كاملين |
| T16 النهايات الثلاث | `Street.gd:221-235` (finish/check)، `campaign.gd:642-656`, `163-243` | مغطى | `hud_check.gd:76-106` (إعادة الأهداف والتجاهل) اجتاز فحص الواجهة. لا أثر للنهايات على المستعمرات (ROADMAP 11) |
| T17 توازن الموارد | `run_all.gd:78`، `test_brains.gd:81` (K2)، `nursery.gd:15-19`، `provisions.gd` (27) | مغطى | الهجرة والوراثة والأجيال: لم أجد كودًا لها |
| T18 مستعمرة ابنة | `Street.gd:33,208-233` (fed → نهاية refuge)، `StreetWords.gd:36`، `street_test.gd:196-210` | جزئي | بوابة نهاية، لا نمو مستقل ولا أجيال |
| T19 العربية/الإنجليزية | `hud_check.gd:66,140` (كل مفاتيح atlas مترجمة)، `campaign.gd:549-574`, `council.gd` (cues)، `storm_fall.gd:102` | جزئي | `hud_check` اجتاز فحص الواجهة. لا اختبار لتكبير الخط وقارئ الشاشة |
| T20 الأداء/الحرارة | `view_budget.gd` (11)، `room_lifetime.gd` (31)، `frame_probe.gd` (برمجي llvmpipe فقط) | غير مغطى على هاتف | لا قياس FPS أو حرارة أو ذاكرة على ARM64. 30/60 FPS أهداف فقط |
| T21 رحلة مشي | `journey.gd:20-50`، `campaign.gd:443` (movement_tests)، `truce_journey.gd` | جزئي | مشي آلي في سيناريوهات محددة، لا لعب بشري كامل |
| T22 ترحيل الحفظ | `legacy.gd` + `make_legacy.gd`، `atlas_world.gd:66,221`، `nursery.gd:64`، `storm_fall.gd:83`، `council.gd` | جزئي | نجح حفظ أنشأه 07G وترحيل مرافقة من 08A. لا ملف أصلي من 0.2 |
| T23 ملخص الغياب | `Away.gd` (report)، `World.gd:613-620`، `Hud.gd:579`، `depths.gd:194` | جزئي | الملخص رقمي (وقت ومخزون)، لا إعادة تمثيل. لا اختبار لعرض الملخص في الواجهة |
| T24 مصير الحمولة | `house_test.gd:104`، `yard_test.gd:220`، `World.gd:602-611` (faint_room) | جزئي | الإنقاذ الجماعي وإلغاء الحفر غير موجودين |
