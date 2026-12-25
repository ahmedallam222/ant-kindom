# استلام مملكة النمل | Godot 4.4.1 stable

ابدأ من [تعليمات الاستلام](../AGENTS.md). استعمل نسخة نظيفة من فرع التطوير، وراجع الفرق مع `main` وأي عمل أحدث قبل التعديل. لا تستخدم بيانات لاعب. شغّل من الجذر على Linux مع Git وBash وشاشة GL Compatibility للاختبارات المرئية. كل أمر يفترض نجاح السابق.

```bash
set -euo pipefail
export XDG_DATA_HOME="$(mktemp -d)" SHOTS="$(mktemp -d)"
export GODOT_SILENCE_ROOT_WARNING=1
GODOT=${GODOT:-godot}
"$GODOT" --version
"$GODOT" --headless --path . --import
run() { "$GODOT" --headless --path . --script "res://tests/$1.gd"; }
for t in run_all test_brains lagoon companion depths scene house_test yard_test street_test atlas_world campaign journey frontier_scene nursery team_carry wilds wild_hunter sea sea_scene red_pact nova_return nova_scene root_climb tunnel_supports tunnel_scene economy storm_fall room_lifetime view_budget footing water_response provisions truce_journey council border border_intel night_cycle combat world_director biomes river desert forest chunk_streamer director_view sea_shores marsh cliff colony_life ecology biome_interact pheromone quests ecology_view s5_integration gates terrain_seams frame_budget squad jumping_spider rhino_beetle aphid_herd food_chain night_ecology landmarks vertical macro_look expedition mutations colony_rooms bosses territory_wars world_events release_readiness camera_clear studio_v21 models_glb living_world_v23 hotfix_v201 visual_v210; do
  echo "== $t"; run "$t"
done
run council_probe
# The 07G writer only imports model scripts. From a full Git checkout:
OLD="$(mktemp -d)"
git archive f6783b7a9d626faa35df7c85182b99bb83f20bdb | tar x -C "$OLD"
FIXTURE=$("$GODOT" --headless --path "$OLD" --script res://tests/make_legacy.gd | sed -n 's/^FIXTURE=//p')
test -s "$FIXTURE"
"$GODOT" --headless --path . --script res://tests/legacy.gd -- "$FIXTURE"
# X11 or a local desktop. For software rendering limit CPU threads.
export LP_NUM_THREADS=2
for t in hud_check border_touch council_frames border_frames; do
  "$GODOT" --path . --resolution 960x540 --audio-driver Dummy --rendering-method gl_compatibility --script "res://tests/$t.gd"
done
printf 'Images: %s\n' "$SHOTS"
```

افحص `SCRIPT ERROR` و`ERROR:` و`FAIL` ورمز الخروج. استيراد `--headless` في Godot 4.4.1 قد يطبع `Parameter "t" is null` عند معاينة مشاهد glTF على العارض الوهمي؛ الاستيراد نفسه ينجح، وأي `ERROR:` آخر يبقى فشلاً. لا تستخدم عدد الصور كعدد تأكيدات. التصوير يضبط المواضع والوقت مباشرة، بينما `border.gd` و`truce_journey.gd` يحركان النملة من العش بالمدخلات البرمجية. القياس المنفصل `tests/frame_probe.gd` لن يعطي أداء الهاتف عند تشغيله على معالج رسم برمجي.

## خريطة التنفيذ

- `Main.tscn` يفتح `Main.gd`: مشاهد، إدخال، إيقاف، حفظ. `Hud.gd` يحتفظ بأصابع الحركة والكاميرا والأزرار، ويقرأ الترجمة من `content/` وملفات الكلمات الخاصة بالمناطق. اربط الاختيار عبر `World.action/interact`، وليس في طبقة العرض.
- `World.tick` للحضور. `Away.resume` يوزع الغياب على خطوات ثابتة ويمررها إلى `advance_absent`. لا تمنح معلومة من العرض أو أثناء الغياب. افحص المناطق غير السطحية حتى لا تتفاعل الإحداثيات المشتركة بالخطأ.
- `Save.gd` يقرأ نسختين دوارتين ويختار أحدث نسخة سليمة. `World.fill_missing` يضيف مفاتيح schema 3، و`Council.valid` يتحقق من بيانات الرسولة والمسار معًا. اختبر الحفظ مباشرة بعد الضغط، قبل أول تحديث تالي.
- `Envoy.gd`: إحداثيات XZ. العش الأحمر (26.6، -16.6)، الورقة (19، -11)، حجر المجلس (10، -14.5). موعد الانتظار 50 ثانية محاكاة. ابتعاد المرافق لأكثر من 3.6 وحدات يوقف الرسولة، ثم تعود بعد 28 ثانية. تجدد الزيارة إذا فاتت. ترك السطح أثناء المرافقة يلغيها.
- `Council.gd`: تختار القافلة الحمراء طريق `leaf` عند الانطلاق إن وُجدت قطرة. احتفظ بمكان لحمولتها في المخزن. لا تحتسبها ضمن النزاع عند النبع. القطرة الواحدة تحتاج 16 ثانية مطر محاكى، بحد أقصى واحدة في دورة 120 ثانية. `EnvoyView.gd` و`CouncilView.gd` للعرض فقط.
- `Atlas.gd` و`Frontier.gd` يربطان المناطق الست. `Brains.gd` و`TeamCarry.gd` و`Eco.gd` تحجز العاملات. طاقم المجلس والرسولة منفصلان عن رصيد عاملات العش. [المغامرات والفجوات](COVERAGE.md).

## لقطات الشاشة الاختيارية (X11)

سكربتات التصوير المرئي التالية غير مدرجة في حلقة الـheadless اليومية وتُشغّل اختياريًا عبر `xvfb-run -a` مع GL Compatibility لفحص المظهر البصري يدويًا:

`captures`, `foot_frames`, `garden_frames`, `nova_frames`, `pact_frames`, `root_frames`, `sea_frames`, `storm_frames`, `tunnel_frames`, `water_frames`, `wet_frames`, `model_frames`, `model_gallery`.

## فحص Android

ثبّت قوالب Godot المطابقة وJDK 17 وAndroid SDK، واضبط مساراتها ومفتاح اختبار مؤقت خارج المشروع. صدّر إلى مجلد فارغ خارج المستودع:

```bash
OUT="$(mktemp -d)/preview.apk"
scripts/build_android_apk.sh "$OUT"
unzip -Z1 "$OUT" | grep -E 'Envoy|Council|^lib/'
```

تأكد من ARM64 فقط، وغياب إذن الإنترنت والمفاتيح والحفظ والاختبارات وملفات handoff. توقيع المعاينة المؤقت لا يسمح باستبدال نسخة بمفتاح آخر. لا تحذف نسخة فيها تقدم. تشغيل الجهاز المستقل، فقدان التركيز والإغلاق القسري ووضع الطيران والحرارة ووقت الإطار تتطلب جهازًا فعليًا. توقيع المتجر خارج هذا المسار.
