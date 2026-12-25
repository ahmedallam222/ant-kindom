# 2.1.0 | Visual overhaul · 25 December 2026
> Unreleased on PR #16. The 2.1.0 APK is not published yet.

- Translucent rain streaks and ground splash rings; filmic lighting with much thinner fog.
- Detail albedo/normal/roughness maps for the Blender models, dark bronze mandibles, glossy eyes, contact shadows.
- 512px ground textures with a second fine tiling layer; glossy ruby berry; foliage root-to-tip shading.
- Soft runic rings and glowing path runes in the nest; softer mushroom gills.
- HUD top-centre stacking fixed; APK script reads the version from the export preset.
- Review cleanup: library AO maps, rain-only splash rings with cell caching, biome-aware fine ground detail, natural pebble/dew shading, higher-precision normals, and layered orchard soil.
- Save schema 3 unchanged. `version/code=220`.

# 2.0.1 | إصلاح حفظ الكائنات وديدان المطر ودعائم MultiMesh · 24 ديسمبر 2026

- قتل الخنفساء القشرية أو العنكبوت القافز لم يعد يترك `hp` سالبًا، فيبقى `Save.commit()` ناجحًا و`Ecosystem.valid` صارمًا.
- دودة المطر المحصودة تبقى محصودة حتى يتوقف المطر، ثم تُدفن وتظهر في الزخّة التالية.
- `ModelLib.mesh_of()` يجمع كل أجزاء الدعائم المركّبة (`acorn` و`pinecone` و`mushroom_cluster`) في `ArrayMesh` واحد مجمّع حسب الخامة.
- schema 3 كما هو. الإصدار `2.0.1` (`version/code=211`).

# 2.0.0 | V2.3 Living world, campaign, and surprise events · 23 ديسمبر 2026

- غطاء أرضي كثيف لكل المناطق بدعائم `.glb` وحطام مناسب للبيئة، مع مسارات عاملات تجمع الفتات بين الغذاء والعش.
- `Ecosystem`: دعسوق وخنفساء قشرية وحلزون ويسروع وعنكبوت ودبور وديدان مطر ويراعات بسلوك مستقل وتفاعل مع اللاعب والكائنات الأخرى.
- المعالم الأربعة صارت مغامرات متعددة المراحل بمكافآت دائمة: رحيق، سرعة، هجوم السرب، وحجم/دفاع السرب.
- لوحة حملة في الدفتر وحبة هدف اختيارية على الواجهة، مع مكافآت يومية متكررة بعد التأسيس.
- أحداث غير متوقعة: غنيمة نزهة، ظل طائر مع احتماء، زخّة شمس وديدان، وغارة حمراء على الحمولة. السرعوف يتموّه بنبض مقروء، والزعيمان يومضان عند إشارة الضربة.
- schema 3 كما هو. الإصدار `2.0.0` (`version/code=210`).

# 2.0.0-dev.2 | V2.2 Blender glTF studio models · 23 ديسمبر 2026

- خط Blender headless يبني نماذج منحوتة ومشطوفة للمعالم الأربعة، وطوائف النمل، والزعماء، وكائنات العالم المفتوح، ودعائم الأرض، ويصدّرها إلى `assets/models/` بحزمة أقل من 5MB.
- `ModelLib` يحمّل المشاهد ويكاشها، والعروض (`LandmarkView` و`LivingView` و`Phase4View` و`EcologyView` و`Critter` ومشاهد المناطق) تعرض الـglb بدل الكرات والمكعبات والأسطوانات.
- حركة الأرجل والحمولة وعقارب الساعة وأطوار الزعماء تبقى كما هي. schema 3 كما هو. الإصدار `2.0.0-dev.2` (`version/code=202`).

# 2.0.0-dev.1 | V2.1 Studio visual fixes · 23 ديسمبر 2026

- كاميرا السطح تتصادم مع المعالم والجذوع والصخور والقصب في كل المناطق بما فيها المنطقة 0، مع تنعيم وعدم الغوص تحت التضاريس، وإطار قتال يُبقي النملة والزعيم ظاهرين.
- الحمولة صارت بحجم الفك أمام الرأس، وأُزيلت الأقراص البيضاء العائمة فوق الأكتاف.
- دفتر الحقل: صف سفلي ثابت لزر «حفظ ومتابعة»، بلا تداخل أزرار في كل التبويبات، وخريطة عالم بأشكال مناطق عضوية وأيقونات عش ومعالم وحدود زعماء.
- خامات PBR متبلطة (`assets/textures/`، أقل من 2MB) للتربة والعشب والرمل والطين واللحاء والخشب والحجر مع مزج مناطق، وتلاشي ظل اتجاهي أنعم.
- فيضان وبركة بماء متحرك شفاف مع رغوة شاطئ، مطر أوضح، وليل بإضاءة قمر وبريق دافئ مقروء.
- إحماء مواد الخارج أثناء الوجود في العش، وعشب الحديقة 34,473 مثلثًا على الجودة المتوازنة.
- schema 3 كما هو. الإصدار `2.0.0-dev.1` (`version/code=201`).

# 1.0.0 | Phase 5 · 23 ديسمبر 2026

- **أداء 60 إطار وجودة قابلة للضبط:** الجودات الخفيفة/المتوازنة/السينمائية تضبط أعداد MultiMesh وسقوف المطر واليراعات والظل ومسافات الأوراق وبث المناطق. أُزيلت تخصيصات الإطار الساخنة في السرب والزعماء والأقاليم والفيضان، وصار عرض الكائنات والزعماء يُقصّ بالمسافة. إحماء الشيدر يشمل عروض المراحل 1–4 عند الإقلاع. الدفتر يضيف سقف 30/60 وجودة ديناميكية اختيارية.
- **امتثال التصدير:** `1.0.0` (`version/code=150`)، الحزمة `org.antkingdom.living.previews5`، ARM64 فقط، immersive وedge-to-edge، `min_sdk=24`، `target_sdk=36`، وإذن `VIBRATE` فقط. `scripts/build_android_apk.sh` يصدّر ويفحص `apksigner` و`zipalign -P 16` و`aapt2` و`readelf` عند توفر الأدوات.
- **جاهزية اللعب:** زر الرجوع يغلق تبويب الدفتر ثم اللعب، والإيقاف/الاستئناف يبقيان بلا إدخال عالق. اختبار `release_readiness` يغطي البيانات والجودة والتقدم عبر المراحل 1–4. schema 3 كما هو.
- قوالب Godot 4.4.1 الرسمية ما زالت بمحاذاة ELF 4KB؛ رفع المتجر ينتظر قوالب 16KB وقياس هاتف فعلي.

## 0.14.0-dev.p4 | Phase 4 · 23 ديسمبر 2026

- **زعماء مقروءون:** السرعوف السحلبي (`camouflage_ambush → dual_scythe_telegraph → leap_strike → exposed_thorax_window`) وضفدع البركة (`throat_swell_telegraph → sticky_tongue_lash → splash_jump_shockwave → recovery_window`) مع طور هائج تحت 50٪ صحة، نافذة ضعف تستفيد من الفك الساحق وحمض النمل، كأس وغنيمة `royal_jelly`، وإعادة ضبط عند الانسحاب أو الإغماء. شريط زعيم مضغوط للاسم والصحة والطور.
- **حرب أقاليم:** ستة قطاعات نفوذ مع دوريات حمراء وقوافل إمداد وغارات مضادة بعد الاستيلاء. الهجوم والتجمّع يقلبان القطاع ويمنحان طرقًا أأمن وحملًا أسرع وغنائم أندر. تبويب العالم في الدفتر يعرض القطاعات والزعماء والطقس.
- **طقس وأحداث كبرى:** دورة `clear → overcast → rainstorm_flood` مع مطر وفيضان، وطوف نمل حي عند دخول ماء الفيضان. خرطوم الحديقة والجزّازة يُنذران باتجاه وظل ويدفعان الكائنات ويُسقطان مؤنًا دون قتل فوري.
- schema 3 محفوظ؛ الحقول `bosses` و`territory` و`world_events` تُملأ افتراضيًا. التحقق يُسجَّل في `BUILD_STATUS.md`.

## 0.13.0-dev.p3 | Phase 3 · 23 ديسمبر 2026

- **بعثة مخاطرة/مكافأة:** مضاعف الندرة يرتفع مع البعد عن العش ومع الليل. الغنيمة (`golden_nectar`, `rare_chitin`, `spider_silk`, `royal_jelly`) تبقى غير مودعة حتى العودة للعش أو مخفر إمداد ميداني يُبنى بتكلفة موارد ويعالج/يعيد التموين. الإغماء يُسقط جزءًا واضحًا من الغنيمة غير المودعة دون قفل التقدم.
- **طفرات وطوائف:** فكان ساحقان (ضرر أعلى وكسر دروع مع فكّين أكبر ظاهرين)، غدة حمض النمل (رشّ بعيد بمدى وتهدئة وضرر مستمر)، مخالب التسلق/درع سريع (تسلق وطاقة ومراوغة)، وطوائف حراس ثقال وكشافة حمّالة ونمل ممرض.
- **غرف العش:** مزرعة فطر، حظيرة منّ، حضانة ترفع حجم السرب والتعافي، وثكنة دفاع. واجهة لمس مبسطة في تبويب الطفرات. schema 3 محفوظ مع افتراضات للحقول الجديدة.

## 0.12.0-dev.p2 | Phase 2 · 23 ديسمبر 2026

- **قفزة الرسوم لمسار GL Compatibility:** خرائط PBR إجرائية (albedo/normal/roughness) للتربة واللحاء والأوراق والحجر والكيتين، شيدر ماء متموّج للنهر وبركة الحديقة، تمايل رياح خفيف، قطرات ندى لامعة يمكن هزّها، وأشعة شمس/قمر في الجودة السينمائية مع تباين ليلي أوضح مربوط بـ`NightCycle`. الجودة المنخفضة/المتوازنة/السينمائية تضبط الخرائط والندى والأشعة وميزانية MultiMesh.
- **معالم بشرية:** برطمان عسل في الصحراء (بقعة ذهب خطرة تجذب الدبور ودورية الحمر)، ساعة يد مكسورة في الغابة (عقارب متحركة تحرس رحيقًا نادرًا)، ساحة غطاء زجاجة في المستنقع، وقلعة مكعبات على الجرف بمخبأ وإطلالة.
- **عمودية:** جذع قابل للتسلق في الغابة، جسر ورقة فوق النهر، مجثم مرتفع على الجرف، وفتحة نفق تصل سطح الغابة بالكهف.
- schema 3 محفوظ؛ الحقول `landmarks` و`vertical` تُملأ افتراضيًا. التحقق يُسجَّل في `BUILD_STATUS.md`.

## 0.11.0-dev.p1 | Phase 1 · 23 ديسمبر 2026

- **تحكم السرب على اللمس:** أزرار هجوم / حمل / تجمّع، متابعة ومساعدة تلقائية، علامة هدف، وhit-stop مع اهتزاز خفيف. أُزيل زر رسم الأثر الظاهر للاعب؛ حقل الفيرومون يبقى داخليًا ويظهر فقط أثناء الاستشعار.
- **كائنات جديدة:** عنكبوت قافز بحالات `patrol/stalk/crouch_telegraph/pounce/recover` ومراوغة ثم معاقبة، خنفساء قرنبية تُستألف بالإطعام وتشحن بقرن متأخر الإشارة، وقطعان منّ تُرعى ويُحصد نداها وتُحمى من الغارات.
- **سلسلة غذائية وليل:** الدبور يصطاد المنّ والعاملات ويمكن استدراجه إلى دورية الحمر لتسقط غنائم؛ الليل يرفع العدوان ومضاعف الغنائم ويظهر اليراعات.
- اعتمدت الوثائق خارطة المراحل الخمس الجديدة. التحقق: **64/64** اختبار headless، `hud_check` (`TOTAL fails=0`)، `border_touch` (`Touch failures: 0`)، وترحيل الحفظ القديم (`legacy` PASS). schema 3 محفوظ.

## 0.10.3-dev.p0 | P0-08 (جزئي) · 23 ديسمبر 2026

- إضافة الأيقونات التكيفية والأحادية اللون (`assets/icon_{bg,fg,mono}.svg`) وتفعيل `screen/edge_to_edge=true` في `export_presets.cfg`، ورفع الإصدار الموحّد إلى `0.10.3-dev.p0 (103)`. فُحصت حزمة `ant-kingdom-p0-08.apk` (`unzip -tq`, `zipalign -c 4`, `apksigner verify`). تبقى محاذاة ELF `16KB` و`API 36`/Gradle واختبار الهاتف الفعلي مفتوحة.

## 0.10.2-dev.p0 | P0 · 23 ديسمبر 2026

- **نقل انتقائي لإصلاحات PR #2 عبر المناطق الخمس المتصلة (`river`, `desert`, `forest`, `marsh`, `cliff`) + خارطة الطريق + CI:** توحيد ارتفاع التضاريس (`TerrainMesh` / `BiomeRegistry.height`) وإغلاق شقوق `WildView` (`terrain_seams` **62/62**، أسوأ غوص `0.000 m`)، أولوية البوابات في `World.gd` (`gates` **88/88**)، تحميل تدريجي `ChunkStreamer` + `Warmup` + تهدئة حفظ `SAVE_GAP := 0.5` (`frame_budget` **14/14**، `chunk_streamer` **8/8**)، تحسين `DirectorView`، إضافة `.github/workflows/godot-ci.yml`، توحيد الإصدار `0.10.2-dev.p0 (102)` بين `project.godot` و`export_presets.cfg`، واعتماد `ROADMAP.md` و`NEXT_TASK.md`. اجتاز التحقق: **58/58** اختبار headless، `hud_check` (`TOTAL fails=0`)، `border_touch` (`Touch failures: 0`)، وترحيل الحفظ القديم (`legacy` PASS). اختبار الهاتف الفعلي وعوائق Google Play ما زالت مفتوحة.

## 0.8.0-dev.2 | 08B · 21 ديسمبر 2026

- **إصلاحات تدقيق S0–S5:** إصلاح تزامن المطر والطوف (`River.gd`/`RiverView.gd`) مع إنزال آمن عند الشلال، إضافة مهل 30 ثانية ومفاتيح اكتشاف مرة واحدة (`BiomeInteract`/`Forest`/`Marsh`/`Cliff`)، تحسين تنعيم الحدود المشتركة (`BiomeRegistry`) ومنطقة سكون فخ الرمل (`Desert`)، تقييد `human_seen` بالقرب والتنقل السريع أثناء الركوب/السباحة (`Quests`)، رفع `cam.far` إلى `260`، تأكيد مزدوج لمسح الفتحات، نغمة `bell` وإعادة تشغيل `Ambient.resume()`، ضبط زر `tab_colony` ومساحة الأمان (`Hud.gd`)، وترحيل `Save.fill_missing()`. اجتاز التحقق: 55/55 اختبار headless، `hud_check` (0 fails)، `border_touch` (0 fails)، وترحيل `07G` و`08B` و`S5` (`PASS`).
- رسولة دورية، مهلة انتظار وعودة، مساران من العش وذاكرة للقرار. ماء محدود وطريق يتغير بعد المطر.
- ورقة بشبكة منحنية وعروق، أثر ومؤشر خريطة، وأزرار بالعربية والإنجليزية. تعديلات على حجب النباتات واللافتة وحلقة المرافقة ومكان الحجر.
- إلغاء التأكيد عند فتح الدفتر أو فقدان التركيز، ومنع إصبع ثانٍ من تنفيذ زر التفاعل أثناء الضغط عليه.
- [سجل التحقق](docs/Test-results-08B.txt) و[طريقة إعادة الاختبارات](docs/RUNBOOK.md).
- G0 · ثلاث درجات جودة في الدفتر: خفيف، متوازن، سينمائي. تُختار تلقائيًا في أول لعب حسب الهاتف وتُحفظ. السينمائي يضيف توهجًا، وتدرّج ألوان فيلمي، وظلالًا أدق وأبعد، وتنعيم حواف أعلى وضباب شمس أقوى على السطح. لم يُقس على هاتف فعلي.
- G1 · المطر يبلّل التربة تدريجيًا، وتمتلئ المنخفضات ببرك داكنة عاكسة عليها حلقات قطرات تتحرك. الحلقات لا تظهر في الجودة الخفيفة. يلمع درع النمل ويغمق وتظهر عليه قطرات في الحديقة فقط، ويجف داخل العش وتحت الأرض. فُحص على لقطات الجودات الثلاث بالمطر وبدونه (`tests/wet_frames.gd`). لم يُقس على هاتف فعلي.
- G2 · مظهر سينمائي للكهف والعش والغرف الداخلية: أشعة ضوء ناعمة من السقف، تدرّج ألوان فيلمي وتوهج، مصابيح تتراقص، ظلال أنعم في الغرف. في الكهف تنعكس أضواء الماء على الجدران وتسقط قطرات تصنع حلقات في البرك. البحيرة في السينمائي: مسار لمعان الشمس، خط ضوء القمر ليلًا، انعكاسات ضوء أدق تحت الماء وتوهج الماء عند النظر نحو الشمس.
- G3 · لقطة قريبة للنملة: الضغطة الرابعة على زر التقريب تنزل الكاميرا بهدوء قرب النملة بعدسة أضيق، مع حواف شاشة ناعمة كالتصوير السينمائي، وضوء جانبي يحدد شكل النملة في الجودة السينمائية. لم يُفحص آليًا بعد؛ شكل اللقطات والأداء على الهاتف لم يُفحصا.
- S3 · توسيع العالم المفتوح بلا بوابات: ثلاث مناطق متصلة (`river`, `desert`, `forest`) عبر `BiomeRegistry` و`ChunkStreamer` (LRU بميزانية 1 في `low_fx` و3 في المتوازن/السينمائي)، ودورة ليل/نهار (`NightCycle`)، وقتال تكتيكي (`Combat`)، ومخرج أحداث بشرية (`WorldDirector` + `DirectorView`)، وتحسينات المرحلة 09 للبحيرة (`ALT_SHORES`، تيار مرتبط بالمطر، وملاجئ تخفيف استهلاك الهواء)، ومفردات ثنائية اللغة (`content/S3Words.gd`). اجتاز التحقق: 46/46 اختبار headless، `hud_check` (0 fails)، `border_touch` (0 fails)، وترحيل الحفظ القديم (`legacy` PASS). اختبار الهاتف الفعلي ما زال مفتوحًا.
- S4 · مناطق المستنقع والجرف وحياة المستعمرة والبيئة: إضافة منطقتي `marsh` و`cliff` (`Marsh`/`MarshView`، `Cliff`/`CliffView`) في `BiomeRegistry` و`ChunkStreamer` (5 مناطق متصلة)، وحياة المستعمرة والتقدم (`ColonyLife`: مهارات وتخصصات وتربية المن والأجيال والمستعمرة الجديدة والطيران)، وكائنات حية (`Ecology`: دبور وأم أربع وأربعين ونمل جيشي)، وأحداث بشرية متأخرة (`lawn_mower`، `spray_cloud`) في `WorldDirector`، ومفردات ثنائية اللغة (`content/S4Words.gd`). اجتاز التحقق: 50/50 اختبار headless، `hud_check` (0 fails)، `border_touch` (0 fails)، وترحيل الحفظ القديم (`legacy` PASS). اختبار الهاتف الفعلي ما زال مفتوحًا.
- S5 · تفاعلات المناطق، المهام العشر، التنقل السريع، الفيرومونات، وعرض البيئة: تفاعلات حقيقية لكل منطقة (`BiomeInteract`: `rv_board`/`rv_leave`/`rv_scoop`، `ds_oasis`، `fr_glow`/`fr_resin`، `ms_firefly`/`ms_herb`، `cl_vista`/`cl_amber`)، وحقل فيرومونات (`Pheromone`/`PheromoneView`) بأربعة أنواع يبهت بالمطر، ونظام 10 مهام مع استلام صريح للمكافأة (`Quests.claim`) و7 نقاط تنقل سريع، وعرض كائنات `EcologyView`، وإصلاح تموضع `DirectorView` مع `lawn_mower`/`spray_cloud`، وتحديثات `ColonyLife` (راتنج وشعلة وطيران ومنّ) و`Land` (ليل/نهار وشعلة) و`Ambient` (أصوات المناطق)، وتبويب `المستعمرة` وبوصلة المهام وأزرار سريعة في `Hud.gd` ومفردات `content/S5Words.gd`. اجتاز التحقق: 55/55 اختبار headless، `hud_check` (0 fails)، `border_touch` (0 fails)، وترحيل الحفظ القديم (`legacy` PASS). اختبار الهاتف الفعلي ما زال مفتوحًا.

## سجل أقدم

**08A · نقطة حفظ قيد الاختبار** | القوافل والتحالف وتموين العش. [90 تحققًا](docs/Test-results-08A-checkpoint.txt). التالي: [مراجعة العرض واختبار النسخة وتصدير Android](AGENTS.md). آخر APK يخص 07G.

# 07G · خطوات على اللحاء وذاكرة المشاهد

تسلّق الساق غرب العش، وراقب حركة الأرجل وانحناء النباتات. جرّب السباحة والعبّارة في المطر، وارجع للضفة بعد الغوص.

Walk the slope, circle the branch and cross the lagoon in rain. Remote room views are released without resetting progress.

# 07F · Storm fruit

Event schedules per new save, local warnings, persistent cup leaves, saved dew use, rain-sensitive bark, GL timing probe and 07E migration checks.

# 07E · حديقة المطر

بعد قضم توتة الغرب أو توصيلها، ابحث شرق البركة عند (15، 4)، أو انتظر عودة الكشافة قرب العش. للنبتة 3 ثمار و4 دورات نمو أخرى بالمطر. خصصنا أدوار الاستطلاع والجمع والرعاية بحد أقصى 3 عاملات، مع ذاكرة محلية للخطر وطريق بديل. التخصيص للبناء والحضانة وتنوع مواقع الموارد ما زال مفتوحًا.

# 07D · نفق مزرعة الفطر

في الكهف عند (24.4، 12.5) احفر 3 مرات. كل مرة تخصم 8 طاقة. ثبّت دعامتين ببذرتين، واحفر مصرفًا جنوب غرب الوجه، أو اضغط الردم مرتين لاسترداد البذور. الفرع الخام ينهار في المطر إن غمره الماء. الفرع الجاف المدعّم ينقل الفطر إلى باب العش. اختبر مخرجه في الحديقة عند (4.6، 20.2). يبقى التوسّع الحر خارج هذا الممر مفتوحًا.

# 07C · طريق الغصن

اقترب من النقط الكهرمانية عند (-12.3، 8.85) أو (-5.7، -6.95). أعلى العصا يتقدم على اللحاء، وأسفلها يرجع، والجانبان يدوّران النملة حول الغصن. تنحني الأرجل حسب نصف القطر. يمكنك الإفلات مع الحمولة. الحركة تتبع اتجاه المسار حتى لو سحبت الكاميرا قبل أول إطار. المسار محدد وليس تسلقًا حرًا لكل النباتات. اختبار الهاتف وتلامس كل قدم بصريًا مفتوحان.

# 07B · نوفا بعد العاصفة

بعد 90 ثانية محاكاة قد تفلت نوفا مصابة. افحص الحرير الممزق عند الشبكة، ثم أطعمها أو اضغط «رافق» بفك فارغ. توجه معها إلى الممرضة عند (2.4، 15.6). تنتظر إذا ابتعدت وتبطئ في المطر. الثقة مرة واحدة، وهوية المنقذ محفوظة. صححنا فشل الحفظ إذا توقف التطبيق فور إطعامها أثناء المرافقة. مسارها خط مباشر، وتتبّع آثارها قبل اللقاء محدود.

# 07A • Red pact • 2026-12-20 • source milestone

Keep early sharing, add late escort and food diplomacy, persist scout progress, allow a truce after failed trade and correct the depleted-site notice. Android package stays at 0.6 until the next preview.

# The Sunken Sea 0.6.0 • 2026-12-20

Swim from the banks or island, dive into the reef and take a two-way passage to the root cave. Add depth-aware interactions, movable sonar objective, air management, a branching fry rescue, coral harvests, reversible current, procedural underwater rendering and a local orchid mantis encounter. Preserve schema 3 with defaults for older worlds. Separate Android preview.

# 0.5.0 • Western Wilds preview • 2026-12-20

Expand the continuous garden westward into four habitats. Add a two-worker berry convoy, weather-dependent guide, pollen orchard, dew spring, twin seals and a reusable root passage. Update bilingual trail guidance, map, save validation and low-FX culling. Separate Android ID. See BUILD_STATUS.md for measured scope and limitations.

# 0.4.0 • White Lands preview • 2026-12-20

Connect House, Yard and Street through Atlas and Frontier. Migrate saves, isolate room hazards, retain regional clocks and add milestones with replay. Lake outlet or cave irrigation changes garden flood depth and worker response. Tended eggs can produce up to four new autonomous workers. Add bilingual maps, cargo meshes, region light and camera handling, and Android license notices. See BUILD_STATUS.md for evidence and open gates.

# 0.3.0 • 2026-12-20 • Underroot

Three underground connections, amber wall and evidence chain, blind hearing-based hunter, nurse with alternate path and credit, mushroom ventilation and physical supply runner, walked-area maps with pins and pages, left-handed input, fixed-grid away simulation, schema 2 save with legacy reader. Android ARM64 preview, separate app ID, no release keystore. Local tests and open device gates are in BUILD_STATUS.md.

# 0.2.0 • 2026-12-20 • Reedwater

Second isolated preview. East bank, lotus island and beacon; persistent raft, red relief convoy, frog hazard and memory, branching return route; scout commands, local contact reports, route hazard memory, camera distance, ambient sound, graphics switch and custom icon. See README.md and BUILD_STATUS.md. Separate Android package and separate profile from 0.1.

# 0.1.0 • 2026-12-20

First 3D garden prototype. One controllable ant, touch and keyboard controls, two local saves, garden and nest, cut or distract rescue, climbable root, lid, sugar trips, rudimentary rain, drain, biscuit and repeating red caravan. Built as an ARM64 Android debug APK. The source tests exercise 41 logic assertions and 7 simulated scene assertions. Device playtesting and all later regions remain open. See BUILD_STATUS.md.
