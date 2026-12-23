# مملكة النمل | ابدأ هنا · Phase 4 · 23 ديسمبر 2026

فرع العمل الحالي للتطوير هو فرع المرحلة 4 حتى الدمج، والأساس `main`. اقرأ [دليل التشغيل](docs/RUNBOOK.md) و[حالة البناء](BUILD_STATUS.md) و[الخطة](ROADMAP.md) و[الأدلة](docs/COVERAGE.md). راجع `git log -5` قبل أي تعديل. [تعليمات 08A وما قبلها](docs/AGENTS-08A.md) للتاريخ وحده.

## ما الذي يعمل الآن؟

اللعبة 3D، Godot 4.4.1 stable مع GL Compatibility، محلية بلا شبكة، عربية وإنجليزية وAndroid ARM64.
- **08B و08C:** تم تنفيذ `tests/border_intel.gd` (تقرير الكشافة المؤرخ، عزل المعرفة عن المخزون الحي عن بُعد، وحدود النفوذ الديناميكية).
- **S0–S5:** عالم مفتوح متصل بلا بوابات عبر 5 مناطق (`river`, `desert`, `forest`, `marsh`, `cliff`) مع `BiomeRegistry` و`ChunkStreamer` (LRU)، تفاعلات المناطق (`BiomeInteract`)، حقل فيرومونات داخلي (`Pheromone`/`PheromoneView`)، 10 مهام باستلام صريح للمكافأة (`Quests.claim`) و7 نقاط تنقل سريع، دورة ليل/نهار (`NightCycle`)، قتال تكتيكي (`Combat`)، مخرج أحداث بشرية (`WorldDirector` + `DirectorView`)، كائنات حية (`Ecology`/`EcologyView`)، حياة المستعمرة وتبويبها في الدفتر (`ColonyLife`)، وتحسينات المرحلة 09 للبحيرة (`Sea`).
- **Phase 1:** تحكم سرب باللمس (`Squad`: هجوم/حمل/تجمّع)، عنكبوت قافز (`JumpingSpider`)، خنفساء قرنبية (`RhinoBeetle`)، قطعان منّ (`AphidHerd`)، سلسلة غذائية واستدراج (`FoodChain`)، وليل يغيّر العدوان والغنائم. العرض في `LivingView`.
- **Phase 2:** خامات PBR وشيدرز GL Compatibility (`MacroTex`/`MacroLook`)، معالم بشرية (`Landmarks`/`LandmarkView`)، عمودية (`Vertical`/`VerticalView`)، وجو/ندى (`AtmosphereView`).
- **Phase 3:** بعثات مخاطرة/مكافأة ومخافر إمداد (`Expedition`)، طفرات وطوائف (`Mutations`)، وغرف عش تحت الأرض (`ColonyRooms`/`ColonyView`).
- **Phase 4:** زعماء (`Bosses`: السرعوف السحلبي وضفدع البركة)، حرب أقاليم (`Territory`)، وطقس/فيضان/طوف نمل وأحداث بشرية (`WorldEvents`/`Phase4View`).
- **التوافق:** احتفظ بـschema 3، بنسختي الحفظ وبالتحميل المتوافق مع 07G و08A/08B وS4. `handoff/` نسخة قديمة معزولة، لا تنسخها فوق العمل الأحدث. لا ترفع مفتاحًا أو بيانات لاعب أو وثائق خاصة أو حزمة APK في الشجرة.

## المفتوح قبل النشر

- **اختبار الهاتف الفعلي:** التثبيت، اللمس الحقيقي، التعليق/الاستئناف، الحرارة وقياس 30/60 FPS.
- **عوائق Google Play المؤكدة:** ترقية قوالب Godot لتوفير محاذاة ELF 16KB (`0x4000`) في `lib/arm64-v8a/*.so` بدلًا من `0x1000` (4KB) الحالية، رفع `targetSdkVersion` إلى 35 مع بناء Gradle، تفعيل `screen/edge_to_edge=true`، وإضافة موارد الأيقونة التكيفية/themed icon.

