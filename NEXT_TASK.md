# Ant Kingdom — Next Task & Active Work Queue

**Current phase:** Phase 1 complete on the working branch; next is Phase 2  
**Engine:** Godot 4.4.1 stable / GL Compatibility  
**Owner approval required for:** store publishing, breaking save schema, or changing engine.

> هذا الملف يحدد المهمة التالية فقط. راجع [ROADMAP.md](ROADMAP.md).

## Completed — Phase 1: Mobile Squad Controls & Living Creatures

- أزرار اللمس **هجوم / حمل / تجمّع** مع متابعة ومساعدة تلقائية للسرب.
- إيقاف تحكم رسم الفيرومون الظاهر للاعب.
- عنكبوت قافز، خنفساء قرنبية، قطعان منّ تفاعلية.
- سلسلة غذائية: الدبور يصطاد ويمكن استدراجه إلى دورية الحمر.
- الليل يغيّر العدوان والغنائم والإشارات البصرية.
- schema 3 محفوظ مع `fill_missing` للحقول الجديدة.

## Current task — Phase 2: Macro-World 3D Graphics Leap

**الهدف:** رفع قراءة العالم المفتوح بصريًا على مسار GL Compatibility دون كسر الحركة أو الحفظ.

**النطاق**
- خامات وماتيريال/شيدرز مضغوطة مناسبة لأندرويد.
- معالم بشرية بمقياس النملة.
- عمودية أوضح للحواف والتسلق.
- الإبقاء على المناطق الخمس وschema 3.

**خارج النطاق الآن**
- زعماء المرحلة 4 وحرب الأقاليم.
- حزمة المتجر النهائية (Phase 5).
- اختبار الهاتف الحقيقي يبقى بوابة جهاز منفصلة.

**القبول**
- لا انحدار في اختبارات headless الحالية.
- لقطات/مشاهد تثبت المعالم والعمودية على GL Compatibility.
- تحديث `BUILD_STATUS.md` بعد التحقق.

## Deferred device / store gates

- اختبار هاتف Android فعلي (لمس، إيقاف/استئناف، حرارة، 30/60 FPS).
- محاذاة ELF 16KB وبناء Gradle / target SDK حسب متطلبات المتجر السارية.
- هذه البنود تُغلق في Phase 5 ما لم يظهر مانع تقني أبكر.

## Handoff note

عند انتهاء أي جلسة: حدّث هذا الملف بأول مهمة تالية فقط، وسجّل الأدلة في `BUILD_STATUS.md`.
