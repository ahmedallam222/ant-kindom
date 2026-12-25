# Ant Kingdom — Next Task & Active Work Queue

**Current phase:** V2.1.0 review cleanup on PR #16 (`cursor/v2.1.0-visual-overhaul-548f`)
**Engine:** Godot 4.4.1 stable / GL Compatibility
**Current state:** HUD fixes and asset-only vendor commit are pushed; bugs 2–5 and three Phase 1 art items remain. Do not merge PR #16. Schema v3 and direct open-world controls stay unchanged.
**Owner approval required for:** store publishing, breaking save schema, or changing engine.

> هذا الملف يحدد المهمة التالية فقط. راجع [ROADMAP.md](ROADMAP.md).

## Completed — Phase 1: Mobile Squad Controls & Living Creatures

- أزرار اللمس **هجوم / حمل / تجمّع** مع متابعة ومساعدة تلقائية للسرب.
- إيقاف تحكم رسم الفيرومون الظاهر للاعب.
- عنكبوت قافز، خنفساء قرنبية، قطعان منّ تفاعلية.
- سلسلة غذائية: الدبور يصطاد ويمكن استدراجه إلى دورية الحمر.
- الليل يغيّر العدوان والغنائم والإشارات البصرية.
- schema 3 محفوظ مع `fill_missing` للحقول الجديدة.

## Completed — Phase 2: Macro-World 3D Graphics Leap

- خامات PBR إجرائية وشيدرز GL Compatibility للتربة/اللحاء/الماء/الندى/أشعة الشمس.
- أربعة معالم بشرية: برطمان العسل، ساعة اليد، ساحة غطاء الزجاجة، قلعة المكعبات.
- عمودية: تسلق جذع، جسر ورقة، مجثم، وفتحة نفق سطح↔كهف.
- schema 3 والمناطق الخمس محفوظة.

## Completed — Phase 3: Expeditions, Mutations & Underground Colony

- بعثات مخاطرة/مكافأة: مضاعف البعد والليل، غنيمة غير مودعة، إيداع في العش أو مخفر إمداد، وفقدان جزئي عند الإغماء.
- طفرات ملموسة: فكان ساحقان، غدة حمض النمل، مخالب التسلق، وطوائف حارس/كشاف/ممرض.
- غرف عش تحت الأرض: مزرعة فطر، حظيرة منّ، حضانة، وثكنة، مع نبضات عاملات وإنتاج قابل للحفظ.
- schema 3 محفوظ مع افتراضات `expedition` و`mutations` و`colony_rooms`.

## Completed — Phase 4: Bosses, Territory Wars & Major Events

- السرعوف السحلبي وضفدع البركة بأطوار مقروءة، نافذة ضعف، طور هائج، وإعادة ضبط عند الانسحاب أو الإغماء.
- حرب أقاليم حية: قطاعات متنازع عليها، دوريات وقوافل وغارات مضادة، واستيلاء بأوامر الهجوم/التجمّع.
- دورة طقس وفيضان مع طوف نمل حي، وأحداث خرطوم/جزّازة متأخرة الإشارة بلا قتل فوري.
- schema 3 محفوظ مع افتراضات `bosses` و`territory` و`world_events`.

## Completed — Phase 5: Android 60fps, Compliance & Release Readiness

- ميزانية الجودة الثلاث تضبط MultiMesh والجسيمات والظلال والمسافات والشيدر، مع إحماء عند الإقلاع.
- سقف 30/60 وجودة ديناميكية اختياريان في الدفتر. زر الرجوع يعالج التبويب ثم اللعب ثم العنوان.
- الإصدار `1.0.0` (`version/code=150`)، ARM64، immersive/edge-to-edge، `min_sdk=24`، `target_sdk=36`، وإذن `VIBRATE`.
- `scripts/build_android_apk.sh` يصدّر ويفحص الحزمة عندما تتوفر أدوات Android.
- schema 3 كما هو.

## Completed — V2.1: Studio visual, camera, UI, water, and foliage fixes

- كاميرا خارجية مع حل تصادم/انسداد، حمولة لا تغطي النملة، دفتر بلا تداخل، خامات PBR حقيقية، ماء فيضان وبركة، وليل مقروء.
- اختبارات `camera_clear` و`studio_v21` و`hud_check` لتداخل أزرار الدفتر.
- schema 3 محفوظ. الإصدار `2.0.0-dev.1` (`version/code=201`).

## Completed — V2.2: Blender glTF studio models

- خط Blender headless في `scripts/blender_models/` يصدّر 25 ملف `.glb` تحت `assets/models/` (أقل من 5MB).
- `ModelLib` يحمّل النماذج للمعالم والنمل والزعماء والكائنات والدعائم مع الإبقاء على حركة الأرجل والحمولة schema 3.
- اختبار `models_glb` يتحقق من الاستيراد والمثلثات وربط العروض. الإصدار `2.0.0-dev.2` (`version/code=202`).

## Completed — V2.3: Living world, landmark adventures, campaign, and surprise events

- تغطية أرضية كثيفة ومسارات عاملات، نظام كائنات بسلوك مستقل، مغامرات المعالم الأربعة، لوحة حملة ومكافآت يومية، وأحداث غير متوقعة.
- اختبار `living_world_v23`. schema 3 محفوظ. الإصدار `2.0.0` (`version/code=210`).

## Current task — Device and store-template gates

**الهدف:** قياس هاتف Android فعلي، ثم بناء APK/AAB بقوالب 16KB قبل أي رفع للمتجر.

**خارج النطاق الآن**
- لا تغيّر schema 3.
- لا ترفع مفتاح توقيع أو حزمة APK إلى الشجرة.

## Deferred device / store gates

- اختبار هاتف Android فعلي (لمس، إيقاف/استئناف، حرارة، 30/60 FPS).
- قوالب Godot بمحاذاة ELF 16KB (`0x4000`) وبناء Gradle عند توفر SDK المتجر.
- توقيع المتجر يبقى لدى المالك.

## Handoff note

عند انتهاء أي جلسة: حدّث هذا الملف بأول مهمة تالية فقط، وسجّل الأدلة في `BUILD_STATUS.md`.
