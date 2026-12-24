# مملكة النمل | ابدأ هنا · V2.1.0 · 24 ديسمبر 2026

ابدأ كل فرع من `main`. الخطة المعتمدة هي [Issue #15](https://github.com/ahmedallam222/ant-kindom/issues/15) (ملف `ROADMAP.md` قديم). اقرأ [دليل التشغيل](docs/RUNBOOK.md)، وراجع `git log -5` قبل أي تعديل. الإصدار الحالي `2.1.0` (`version/code=220`)، وschema الحفظ 3.

## ما الذي يعمل الآن؟

اللعبة 3D، Godot 4.4.1 stable مع GL Compatibility، محلية بلا شبكة، عربية وإنجليزية وAndroid ARM64.
- **08B و08C:** تم تنفيذ `tests/border_intel.gd` (تقرير الكشافة المؤرخ، عزل المعرفة عن المخزون الحي عن بُعد، وحدود النفوذ الديناميكية).
- **S0–S5:** عالم مفتوح متصل بلا بوابات عبر 5 مناطق (`river`, `desert`, `forest`, `marsh`, `cliff`) مع `BiomeRegistry` و`ChunkStreamer` (LRU)، تفاعلات المناطق (`BiomeInteract`)، حقل فيرومونات داخلي (`Pheromone`/`PheromoneView`)، 10 مهام باستلام صريح للمكافأة (`Quests.claim`) و7 نقاط تنقل سريع، دورة ليل/نهار (`NightCycle`)، قتال تكتيكي (`Combat`)، مخرج أحداث بشرية (`WorldDirector` + `DirectorView`)، كائنات حية (`Ecology`/`EcologyView`)، حياة المستعمرة وتبويبها في الدفتر (`ColonyLife`)، وتحسينات المرحلة 09 للبحيرة (`Sea`).
- **Phase 1:** تحكم سرب باللمس (`Squad`: هجوم/حمل/تجمّع)، عنكبوت قافز (`JumpingSpider`)، خنفساء قرنبية (`RhinoBeetle`)، قطعان منّ (`AphidHerd`)، سلسلة غذائية واستدراج (`FoodChain`)، وليل يغيّر العدوان والغنائم. العرض في `LivingView`.
- **Phase 2:** خامات PBR وشيدرز GL Compatibility (`MacroTex`/`MacroLook`)، معالم بشرية (`Landmarks`/`LandmarkView`)، عمودية (`Vertical`/`VerticalView`)، وجو/ندى (`AtmosphereView`).
- **Phase 3:** بعثات مخاطرة/مكافأة ومخافر إمداد (`Expedition`)، طفرات وطوائف (`Mutations`)، وغرف عش تحت الأرض (`ColonyRooms`/`ColonyView`).
- **Phase 4:** زعماء (`Bosses`: السرعوف السحلبي وضفدع البركة)، حرب أقاليم (`Territory`)، وطقس/فيضان/طوف نمل وأحداث بشرية (`WorldEvents`/`Phase4View`).
- **Phase 5:** ميزانية الجودة الثلاث، إحماء الشيدر، سقف 30/60 وجودة ديناميكية، زر الرجوع، تصدير `1.0.0` (`version/code=150`)، و`scripts/build_android_apk.sh`.
- **V2.1:** كاميرا سطح مع تصادم وانسداد، حمولة بحجم الفك، دفتر بلا تداخل، خامات PBR متبلطة، ماء فيضان/بركة متحرك، ليل مقروء، وإصدار `2.0.0-dev.1` (`version/code=201`).
- **V2.2:** نماذج glTF من Blender (`assets/models/`، `src/ModelLib.gd`) للمعالم والنمل والكائنات والدعائم، وإصدار `2.0.0-dev.2` (`version/code=202`). أعد البناء بـ`blender --background --python scripts/blender_models/build_all_models.py`.
- **V2.3:** عالم حي كثيف (`BiomeDressing`/`Ecosystem`)، مغامرات المعالم الأربعة، حملة المستعمرة والمكافآت اليومية، وأحداث غير متوقعة، وإصدار `2.0.0` (`version/code=210`).
- **V2.0.1:** تثبيت HP كائنات النظام البيئي، بقاء ديدان المطر المحصودة، وجمع أجزاء دعائم GLB في `ModelLib.mesh_of()`، وإصدار `2.0.1` (`version/code=211`).
- **التوافق:** احتفظ بـschema 3، بنسختي الحفظ وبالتحميل المتوافق مع 07G و08A/08B وS4. `handoff/` نسخة قديمة معزولة، لا تنسخها فوق العمل الأحدث. لا ترفع مفتاحًا أو بيانات لاعب أو وثائق خاصة أو حزمة APK في الشجرة.

## المفتوح قبل النشر

- **اختبار الهاتف الفعلي:** التثبيت، اللمس الحقيقي، التعليق/الاستئناف، الحرارة وقياس 30/60 FPS على ARM64.
- **قوالب المحرك:** حزمة Godot 4.4.1 الرسمية ما زالت تشحن مكتبات ELF بمحاذاة 4KB (`0x1000`). ارفع للمتجر فقط بعد قوالب جاهزة لـ16KB (`0x4000`) والتحقق بـ`readelf`. إعداد التصدير يعلن `min_sdk=24` و`target_sdk=36` وedge-to-edge والأيقونات التكيفية.
