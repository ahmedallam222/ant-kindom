extends RefCounted
const TXT={
	'cred_btn':['الاعتمادات','Credits'],
	'cred_title':['شكر وتقدير','Credits and attribution'],
	'cred_license':['الترخيص: CC BY 4.0','Licence: CC BY 4.0'],
	'cred_mods':['لم تُجرَ أي تعديلات على البنية الهندسية لمجسم النملة. وأثناء التشغيل يُضبط مقياسه، ويُدار 180 درجة حول المحور Y، ويُزاح بحيث تستقر أدنى نقطة فيه على الأرض؛ كما تُطابَق خامة سيقانه مع خامة الجسم، وتُستخدم حركتاه الأصليتان Walk وIdle لتحريك السيقان.','The geometry of the ant model is unmodified. At runtime it is scaled, rotated 180 degrees around the Y axis, and offset so its lowest point rests on the ground; its leg material is matched to the body, and its own Walk and Idle animations drive the legs.'],
	'cred_cc0':['خامات البيئة وعناصرها من Poly Haven وambientCG وPoly Pizza (Kenney وQuaternius وCreativeTrio وhat_my_guy)، وهي متاحة بموجب رخصة CC0 1.0. ويخضع خط Vazirmatn لرخصة SIL Open Font License 1.1، أما المحرك فهو Godot، المرخص بموجب رخصة MIT.','Environment textures and props come from Poly Haven, ambientCG and Poly Pizza (Kenney, Quaternius, CreativeTrio and hat_my_guy) under CC0 1.0. The Vazirmatn font is under the SIL Open Font License 1.1. The engine is Godot, licensed under MIT.'],
	'cred_back':['رجوع','Back'],
 'righty':['يمنى','Right'],'lefty':['يسرى','Left'],
 'runner_seen':['عاملة بشارة خضراء تنقل الفطر عبر الجذر.','A green-marked worker supplies the nest via the root.'],
 'runner_home':['وصل أول فطر حملته العاملة إلى الجحر.','The first mushroom shipment reached home.'],
 'supply_open':['عرف العش طريق الفطر. راقب العاملة عند البئر.','The nest learned the route. Watch the mushroom well.'],
 'ai_supplier':['تتفقّد المزرعة','Checking the farm'],'ai_return':['تحمل الفطر إلى البئر','Taking fungus home'],'ai_empty':['نفد المحصول. تعود بلا حمولة.','Empty crop. Returning without a load.'],
 'ai_hold':['تنتظر مساحة في المخزن','Waiting for storage space'],

 "down_nest": [
  "انزل",
  "Descend"
 ],
 "down_east": [
  "انزل",
  "Descend"
 ],
 "down_west": [
  "انزل",
  "Descend"
 ],
 "out_nest": [
  "الجحر",
  "Nest"
 ],
 "out_west": [
  "الحديقة",
  "Garden"
 ],
 "out_east": [
  "البحيرة",
  "Lagoon"
 ],
 "excavate": [
  "احفر",
  "Dig"
 ],
 "inspect": [
  "افحص",
  "Inspect"
 ],
 "mend": [
  "أصلح",
  "Repair"
 ],
 "uncover": [
  "هواء",
  "Vent"
 ],
 "stopper": [
  "اسدد",
  "Seal"
 ],
 "gather": [
  "اقطف",
  "Pick"
 ],
 "check_farm": [
  "افحص",
  "Check"
 ],
 "ask_nurse": [
  "اسأل",
  "Ask"
 ],
 "read_shell": [
  "تتبّع",
  "Trace"
 ],
 "roll_seed": [
  "دحرج",
  "Roll"
 ],
 "pick_fungus": [
  "فطر",
  "Pick"
 ],
 "fungus": [
  "فطر",
  "Fungus"
 ],
 "under": [
  "الطحلب يمتصّ وقع الخطوات. اتبع الوهج الأخضر.",
  "Moss muffles your steps. Follow the green glow."
 ],
 "return_lake": [
  "أعادك الممر إلى ضفة البحيرة الشمالية.",
  "The passage opens on the north shore."
 ],
 "return_garden": [
  "عدت إلى قوس الفطر في الحديقة.",
  "Back at the mushroom arch in the garden."
 ],
 "gate_clear": [
  "انهار الحاجز. ماذا بقي في الداخل؟",
  "The wall fell. What did they leave behind?"
 ],
 "hollow": [
  "الصدى مزدوج. استشعر الشق ثم احفر من جديد.",
  "Double echo. Sense the seam and dig again."
 ],
 "brood_secret": [
  "الحضانة جافة، ومخزن السكر ممتلئ. أين اليرقات؟",
  "Dry nursery. Full sugar store. Where are the larvae?"
 ],
 "root_mended": [
  "ثبتّ الجذر. راقب الممرضة عند عودتها.",
  "The root is steady. Watch the nurse return."
 ],
 "air_open": [
  "تجدّد الهواء. ينمو الفطر أسرع في الجفاف.",
  "Fresh air. Fungi grow faster in dry weather."
 ],
 "air_sealed": [
  "عزلت الشق. المطر الآن يغذّي الفطر أسرع.",
  "The crack is sealed. Rain now boosts the crop."
 ],
 "feed_home": [
  "سلّم الفطر في مخزن الجحر لتستعيد صحتك.",
  "Store the fungus at home to recover health."
 ],
 "dry_farm": [
  "نفد الفطر. جرّب فتح مجرى الهواء شمالًا.",
  "Farm depleted. Try the vents in the north."
 ],
 "nurse_said": [
  "قالت الممرضة: «حملنا اليرقات بحثًا عن الماء».",
  "The nurse says: We carried them away to find water."
 ],
 "shell_trail": [
  "قشور فارغة تمتد من الجذر إلى حاجز الكهرمان.",
  "Shells lead from the root to the amber wall."
 ],
 "noise_seed": [
  "تتدحرج البذرة. راقب قرون الاستشعار الحمراء.",
  "The seed rolls. Watch the red feelers."
 ],
 "under_sense": [
  "النبضات أثر للصوت. الطحلب الأخضر آمن.",
  "Ripples trace sound. Green moss is safe."
 ],
 "warning": [
  "رفع فكّيه! اخرج من الحلقة الحمراء.",
  "Jaws raised! Get out of the red ring."
 ],
 "bitten": [
  "سمع خطواتك. تحرّك بهدوء أو ارجع إلى الطحلب.",
  "It heard you. Creep or get back to moss."
 ],
 "sheltered": [
  "عدت إلى مدخل آمن. حمولة الفك بقيت في مكانها.",
  "Safe at the entrance. Your load stayed behind."
 ],
 "trick": [
  "هاجم البذرة. الطريق مفتوح حتى يستعيد توازنه.",
  "It struck the seed. Move before it recovers."
 ],
 "opened_by_nurse": [
  "عرفت الممرضة الشق القديم وفتحت الحضانة.",
  "The nurse found the old seam and opened the nursery."
 ],
 "nurse_return": [
  "عادت الممرضة بالقشرة إلى الحضانة المهجورة.",
  "The nurse brought the shell back to the nursery."
 ],
 "linked": [
  "نقش الغطاء مسار إجلاء. تركوا السكر بحثًا عن الماء.",
  "The lid marks an escape route from sugar to water."
 ],
 "blind": [
  "مفترس أعمى يسمعك. استخدم التسلّل أو دحرج بذرة.",
  "Blind hunter. Creep quietly or roll a seed."
 ],
 "rv_go_raft": [
  "الطوافة على الضفة. اركبها والتيار يوصلك للشلال.",
  "The raft waits on the bank. Board it and the current carries you to the falls."
 ],
 "rv_go_ride": [
  "دع التيار يحملك. الشلال عند نهاية النهر.",
  "Let the current take you. The falls are at the end of the river."
 ],
 "od_descend": [
  "انزل من الفتحة في أرضية العش.",
  "Descend through the opening in the nest floor."
 ],
 "dp_nurse": [
  "اتبع الوهج الأخضر واسأل الممرضة عن الطريق.",
  "Follow the green glow and ask the nurse for the route."
 ],
 "dp_gate": [
  "البوابة الكهرمانية مسدودة. احفرها.",
  "The amber gate is sealed. Dig through it."
 ],
 "dp_archive": [
  "افحص سجل الحضنة خلف البوابة.",
  "Inspect the brood record past the gate."
 ],
 "dp_mend": [
  "الجذر مكسور عند العقدة. أصلحه.",
  "The root is broken at the knot. Mend it."
 ],
 "dp_vent": [
  "افتح فتحة التهوية عند المزرعة.",
  "Open the vent by the farm."
 ],
 "dp_farm": [
  "اقطف الفطر من المزرعة.",
  "Gather mushrooms at the farm."
 ],
 "dp_out": [
  "خذ الحمولة إلى بئر الفطر واصعد.",
  "Carry the load to the mushroom well and climb."
 ],
 "d_shaft": [
  "بئر الفطر يعيدك إلى الجحر.",
  "The mushroom well leads home."
 ],
 "d_west": [
  "قوس فيروزي يفتح على الحديقة.",
  "The turquoise arch opens to the garden."
 ],
 "d_east": [
  "دفء الشمس. البحيرة خلف القوس الذهبي.",
  "Sunlight. The lagoon is beyond the golden arch."
 ],
 "d_root": [
  "الجذر مكسور. آثار الممرضة تتوقف هنا.",
  "The root broke. The nurse’s tracks stop here."
 ],
 "d_gate": [
  "وراء الكهرمان صدى أجوف.",
  "The amber wall sounds hollow."
 ],
 "d_farm": [
  "مزرعة فطر. تغيّر التهوية سرعة نموّها.",
  "A fungus farm. Airflow changes its growth."
 ],
 "d_archive": [
  "قشور بيضاء حول أكوام السكر.",
  "White shells surround the sugar."
 ],
 "d_shell": [
  "من ترك هذه القشور؟ افحصها عن قرب.",
  "Who left these shells? Take a closer look."
 ],
 "d_vent": [
  "مجرى بارد يصل إلى قوس الحديقة.",
  "A cold vent runs up to the garden."
 ],
 "d_resin": [
  "سدادة راتنج على حافة شقّ رطب.",
  "A resin plug beside a damp fissure."
 ],
 "lake_cave": [
  "فتحة دافئة تحت فطر الضفة. انزل إلى الأعماق.",
  "Warm air under the shore mushrooms. Descend here."
 ],
 "garden_spores": [
  "أبواغ جديدة على القوس من مجرى الهواء المفتوح.",
  "Spores drift up through the open vent."
 ],
 "fungus_home": [
  "وصل الفطر إلى العش. استعدت بعض الصحة.",
  "Fungi delivered. Health restored."
 ],
 "hush": [
  "خطوات خفيفة. الاندفاع يكشفك.",
  "Soft steps. Dashing gives you away."
 ],
 "silent": [
  "تسلّل",
  "Creep"
 ],
 "deep": [
  "الأعماق",
  "Depths"
 ],
 "pin": [
  "علّم مكاني",
  "Mark here"
 ],
 "unpin": [
  "امسح العلامة",
  "Clear mark"
 ],
 "mask": [
  "آثارك   /   مداخل   /   اكتشافات",
  "Tracks   /   Exits   /   Discoveries"
 ],
 "recap": [
  "دقائق عالم مضت",
  "world min away"
 ],
 "watch": [
  "المفترس يستمع",
  "Listening"
 ],
 "attack": [
  "انقضاض",
  "Strike"
 ],
 "resting": [
  "يسترد توازنه",
  "Recovering"
 ],
 "n_search": [
  "الممرضة تبحث عن الطريق",
  "Nurse · searching for a path"
 ],
 "n_guide": [
  "الممرضة تتجه للحضانة",
  "Nurse · heading to the nursery"
 ],
 "n_dig": [
  "الممرضة تفتح الشق",
  "Nurse · digging at the seam"
 ],
 "n_shelter": [
  "الممرضة تبتعد عن الخطر",
  "Nurse · backing away from danger"
 ],
 "n_rest": [
  "الممرضة تحرس الحضانة",
  "Nurse · guarding the nursery"
 ],
 "records": [
  "سجل الرحلة",
  "Trip log"
 ],
 "prev": [
  "أقدم",
  "Older"
 ],
 "next": [
  "أحدث",
  "Newer"
 ]
,

 'muted':['الصوت مغلق','Sound off'],'sound':['الصوت يعمل','Sound on'],
"call_nova": ["نوفا، اتبعيني", "Nova · Follow"], "stop_nova": ["نوفا، انتظري", "Nova · Wait"], "talk_nova": ["اسأل نوفا", "Check on Nova"], "nurse_nova": ["أطعم نوفا", "Feed Nova"], "healed": ["تعافت نوفا. تتذكّر أنك أطعمتها.", "Nova recovered. She remembers your help."], "refuses": ["نوفا مصابة. أحضر لها فتاتة أو سكّرًا.", "Nova needs food before she can follow."], "following": ["نوفا تتبع خطواتك ما دمت قريبًا.", "Nova follows your tracks while you stay close."], "waiting": ["ستنتظرك نوفا هنا.", "Nova will wait here."], "nova_shelter": ["توقفت نوفا عند الخطر. ارجع إليها.", "Nova sensed danger and stopped. Return to her."], "nova_warning": ["نوفا تحذّرك: ضفدع بين القصب!", "Nova warns of a frog in the reeds."], "detail": ["جودة متوازنة", "Balanced"], "cinema": ["جودة سينمائية", "Cinematic"], "light": ["وضع خفيف", "Light mode"],


 "lake": [
  "رائحة ماء عذب. اتبع وميض القصب.",
  "Fresh water. Follow the shimmer among the reeds."
 ],
 "shore": [
  "اركب الورقة، أو اتبع الضفة شمالًا إلى الجذر.",
  "Ride the leaf or take the root on the north shore."
 ],
 "north": [
  "الجذر الضيق يصل إلى جزيرة اللوتس.",
  "A narrow root reaches Lotus Island."
 ],
 "island": [
  "لؤلؤة تحت اللوتس. مَن ينتظر على الحافة؟",
  "A pearl below the lotus. Who waits on the rim?"
 ],
 "stranded": [
  "الصغار عالقون. ادفع الغصن عند الحافة الشرقية.",
  "Stranded brood. Push the log on the east rim."
 ],
 "east": [
  "ثبّت الغصن لتصل الجزيرة بالضفة.",
  "Lodge the branch to reach the island."
 ],
 "sanctuary": [
  "ملجأ بارد. مكان اللؤلؤة فارغ.",
  "A cold shelter. The pearl socket is empty."
 ],
 "safe": [
  "وصل الموكب عبر الجسر الذي فتحته.",
  "The convoy crossed your bridge to safety."
 ],
 "red_help": [
  "فتحت الحارسة الجسر بعد أن تقاسمتم الطعام.",
  "A guard opened the bridge after you shared food."
 ],
 "reed_hide": [
  "هنا تحجبك الورقة عن عيني الضفدع.",
  "The leaf hides you from the frog."
 ],
 "frog_hit": [
  "أصابك اللسان! احتمِ تحت ورق الضفة.",
  "Caught! Hide under a leaf on the bank."
 ],
 "frog_miss": [
  "أخطأ الضفدع. اعبر أثناء استراحته.",
  "It missed. Cross while the frog rests."
 ],
 "shift": [
  "غيّر الضفدع موقعه بعد محاولتين فاشلتين.",
  "Two misses. The frog moved its ambush."
 ],
 "shore_respawn": [
  "نجوت تحت الورقة. الحمولة في موقع الإصابة.",
  "Safe under the leaf. Cargo stayed where you fell."
 ],
 "tongue": [
  "انكمشت الحنجرة! ابتعد عن الحلقة الحمراء.",
  "Its throat tightened! Leave the red ring."
 ],
 "water_hint": [
  "بلورات فيروزية على اليمين تقود إلى البحيرة.",
  "Turquoise stones lead east to the lagoon."
 ],
 "sailing": [
  "على الورقة",
  "Afloat"
 ],
 "pearl_get": [
  "اللؤلؤة",
  "Pearl"
 ],
 "bridge_make": [
  "ادفع",
  "Push"
 ],
 "offer": [
  "أضئ",
  "Light"
 ],
 "listen_party": [
  "اسمع",
  "Listen"
 ],
 "ride": [
  "اركب",
  "Ride"
 ],
 "beckon": [
  "نادِ",
  "Call"
 ],
 "decoy": [
  "شتّت",
  "Distract"
 ],
 "sail": [
  "تجرّ الحشرة الورقة. الوزن يبطئها.",
  "A water bug tows the leaf. Cargo slows it down."
 ],
 "called": [
  "تقترب الورقة من ضفتك.",
  "The leaf is coming to your bank."
 ],
 "pearl_found": [
  "احمل اللؤلؤة إلى الملجأ جنوب شرق البحيرة.",
  "Carry the pearl southeast to the shelter."
 ],
 "branch": [
  "انحشر الغصن بين الضفتين. تحرّك الموكب.",
  "The log caught. The convoy starts across."
 ],
 "lit": [
  "أضأت الملجأ. صار ضوؤه يهدي العائدين.",
  "Shelter lit. Its beacon guides travellers home."
 ],
 "witness": [
  "وجدنا نقش طريقين على ظهر الغصن.",
  "We found two paths carved into the log."
 ],
 "waters": [
  "البحيرة",
  "Lagoon"
 ],
 "pearl": [
  "لؤلؤة",
  "Pearl"
 ],
 "pick_pearl": [
  "اللؤلؤة",
  "Pearl"
 ],
 "worker": [
  "عاملة",
  "Worker"
 ],
 "bold": [
  "جريئة، تعود لفحص التحذير مبكرًا",
  "Bold · checks warnings sooner"
 ],
 "careful": [
  "حذرة، تتذكّر الخطر لمدة أطول",
  "Cautious · remembers danger longer"
 ],
 "ai_wait": [
  "تستريح عند الجحر",
  "Resting at home"
 ],
 "ai_scout": [
  "تستكشف محيط العش",
  "Exploring nearby"
 ],
 "ai_seek_report": [
  "راجعة لتسمع الأخبار",
  "Returning for news"
 ],
 "ai_to_sugar": [
  "تتبع خبر السكر",
  "Following a sugar report"
 ],
 "ai_haul": [
  "تحمل السكر إلى العش",
  "Carrying sugar home"
 ],
 "ai_danger": [
  "تتراجع لتحذّر الأخريات",
  "Retreating to warn others"
 ],
 "ai_high_path": [
  "تسلك الجذر العالي",
  "Taking the high root"
 ],
 "ai_investigate": [
  "تختبر تحذيرًا قديمًا",
  "Checking an old warning"
 ],
 "ai_correction": [
  "تنقل خبر نفاد السكر",
  "Reporting an empty source"
 ]
,

 'unplug':['افتح الشق','Unplug'],'seep':['قطرات تسرّبت من شقّ الطين.','Drops seep through a crack in the mud.'],'mud':['انحسرت القطرة وانكشف نقش الطريق المزدوج.','The drop drains and reveals a double trail.'],
 'title':['مملكة النمل','ANT KINGDOM'],'sub':['البحر الغارق','THE SUNKEN SEA'],
 'new':['ابدأ الرحلة','Start exploring'],'resume':['متابعة','Continue'],'slot':['العالم','World'],'broken':['تعذّر فتح الحفظ','Save damaged'],'saved':['استعدنا نسخة حفظ سابقة','Recovered an earlier save'],'failed':['تعذّر الحفظ','Could not save'],
 'exit':['اخرج','Exit'],'enter':['ادخل','Enter'],'deliver':['سلّم','Store'],'lure':['شتّت','Distract'],'cut':['اقرض','Cut silk'],'drain':['احفر','Dig'],'split':['اقسم','Share'],'take_cookie':['احمل','Carry'],'align':['حاذِ الضوء','Align'],'take':['خذ سكّرًا','Sugar'],'listen':['أنصت','Listen'],'drop':['ضَع','Drop'],'pick_seed':['بذرة','Seed'],'pick_crumb':['احمل','Carry'],'pick_sugar':['سكّر','Sugar'],'look':['استشعر','Sense'],
 'run':['اندفع','Dash'],'bite':['عضّ','Bite'],'book':['دفتر','Journal'],'quiet':['مرّ الوقت بهدوء.','A quiet spell.'],'gained':['وصلت حمولة إلى المخزن أثناء غيابك.','A worker delivered sugar while you were away.'],'clock':['تغيّرت الساعة. حُفظ تقدّمك.','Clock changed. Progress kept.'],
 'outside':['المخزن داخل الجحر. ارجع إليه بالفتاتة.','The store is inside the nest. Bring the crumb back.'],'nest':['اتبع الضوء للخروج. المخزن على اليسار.','Head towards the light. Stores are on the left.'],'stored':['وصلت الفتاتة إلى المخزن.','Crumb delivered.'],'loaded':['الفك مشغول. ضَع الحمولة قبل العضّ.','Jaws full. Drop your load before biting.'],'distracted':['البذرة تهزّ الطرف البعيد من الشبكة.','The seed shakes the far edge of the web.'],'prevented':['قطعت الخيط قبل أن تعلق نوفا.','You broke the silk before Nova arrived.'],'freed':['تحرّرت نوفا. اتبع الكشّافة الفيروزية.','Nova is free. Follow the turquoise scout.'],'channel':['فتحت مجرى يخفّف الفيضان.','Your channel drains the footprint.'],'peace':['اقتسمت الفتات مع النمل الأحمر.','You shared the biscuit with the red ants.'],'mark':['انعكاس القطرة كشف نقش الطريق المزدوج.','The drop reveals a double trail in the lid.'],'return':['أعِد السكّر إلى المخزن داخل الجحر.','Bring sugar to the store inside the nest.'],'cave':['صدى خلف الفطر. اضغط «انزل» عند القوس.','Echo behind the arch. Press Descend.'],'smell':['فيروزي للبحيرة. اقترب من عاملة لتفهمها.','Teal for water. Stand by a worker to read its intent.'],'normal':['خفتت الروائح.','Scent view off.'],'full':['ضَع حمولتك أولًا.','Drop your load first.'],'danger':['اهتزّ الخيط! ابتعد عن الشبكة.','The silk moved! Dodge away.'],'hurt':['عدت إلى المأوى. بقيت الحمولة عند الشبكة.','Back in shelter. Any cargo fell by the web.'],'threads':['أين العائدات؟ أنقذ نوفا بالبذرة أو اقرض الخيط.','No return tracks. Distract with a seed or cut the silk.'],'stem':['اصعد على طول الجذر نحو الضوء.','Climb along the root towards the light.'],'vista':['من هنا يلمع الغطاء الأزرق.','The blue cap glitters below.'],'found':['غطاء أزرق. تفحّص الضوء في وسطه.','Blue cap. Check the light at its centre.'],'biscuit':['قافلة حمراء تقترب من البسكويتة.','A red caravan approaches the biscuit.'],'pond':['مهد الصغار في أثر قدم. احفر عند الحافة الذهبية.','Brood in a footprint. Dig by the gold rim.'],'echo':['اهتزاز تحت الفطر. اقترب من القوس.','A pulse beneath the mushrooms. Approach the arch.'],'rivals':['وصلت إلى بيت النمل الأحمر.','You found the red colony.'],'alone':['نجت نوفا وحدها وتركت أثرًا في الطين.','Nova freed herself. Tracks mark her escape.'],'route':['اتبعت العاملات طريقك إلى الغطاء.','Workers can now follow your route to the cap.'],
 'open':['امشِ نحو الفطر الفيروزي يسار الضوء وانزل.','Walk to the teal mushrooms left of the light. Descend.'],'garden':['الحديقة','Garden'],'burrow':['الجحر','Nest'],'rain':['مطر','Rain'],'stock':['المخزن','Stores'],'journal':['دفتر الرحلة','Field journal'],'back':['عودة','Back'],'empty':['ابدأ باستكشاف العالم خارج الجحر.','Start by exploring outside your nest.'],'home':['الجحر','Home'],'seed':['بذرة','Seed'],'sugar':['سكّر','Sugar'],'crumb':['فتات','Crumb'],'menu':['الرئيسية','Title'],'locked_w1':['يتفتح بعد العالم ١','Opens after World 1'],'wait':['حفظ ومتابعة','Save & resume'],'reclaim':['ابحث عن الأثر الذهبي للعودة إلى الجحر.','Use scent to find the gold trail back home.'],

# ---- White Lands: regions, gates, atlas, guidance, milestones (added) ----
"z_garden":["الحديقة","Garden"],"z_house":["البيت","House"],"z_lake":["البحيرة","Lagoon"],"z_cave":["الأعماق","Depths"],"z_yard":["ساحة المخلفات","Junkyard"],"z_street":["وراء السور","Beyond the wall"],"z_surface":["الحديقة والبحيرة","Garden and lagoon"],
"to_garden":["الحديقة","Garden"],"to_house":["البيت","House"],"to_lake":["البحيرة","Lagoon"],"to_deep":["الأعماق","Depths"],"to_yard":["الساحة","Yard"],"to_street":["الشارع","Street"],
"arrive_1":["عدت إلى الحديقة.","Back in the garden."],
"arrive_2":["البيت: أرضه ناعمة وأخطاره كبيرة. تحرّك بحذر.","Inside the house: soft floors, huge dangers. Move with care."],
"arrive_3":["ضفة البحيرة.","The lagoon shore."],
"arrive_4":["الأعماق: الصوت يحميك أو يفضحك.","The depths: sound can hide you or give you away."],
"arrive_5":["ساحة المخلفات: علب وزجاج وساعات تتكتك.","The junkyard: tin cans, glass and ticking watches."],
"arrive_6":["وراء السور: الرصيف مكشوف. راقب الظل والطائر.","Beyond the wall: open pavement. Watch the shade and the bird."],
"a_bell":["صرّف","Drain"],"a_valve":["اروِ","Irrigate"],
"a_spill":["رنّ الجرس. المجرى الجديد يصرف المطر من مهد الصغار إلى البحيرة.","The bell rang. Rain now drains from the nursery into the lagoon."],
"a_irrigate":["فتحت الصمام. ماء المطر يروي الفطر ما دام مجرى الحديقة مغلقًا.","The valve waters the fungi in rain while the garden drain is shut."],
"a_shallows":["المطر مستمر، لكنك تقدر تعبر المهد الآن.","Still raining, but you can cross the nursery now."],
"a_watered":["الماء يرشح من الصمام. يسرع نمو الفطر تحت المطر.","Water seeps through the valve. The fungi grow faster in rain."],
"a_channel":["حرّكت حجر الجرس وفتحت قناة للصوت.","You shifted the bell stone and opened a sound channel."],
"a_sound":["مخرج واحد للمطر: جرس البحيرة يصرفه، وصمام الأعماق يروي الفطر.","One outlet: the lake bell drains rain, the cave valve irrigates fungi."],
"a_scout":["كشّافة: زرتَ ثلاث مناطق من العالم.","Scout: you have explored three regions."],
"a_heal":["أنقذتَ الخنفساء بنفسك، فتذكّرك الصغار.","You freed the beetle yourself. The small folk remember."],
"a_all":["زرتَ المناطق الست: الحديقة والبيت والبحيرة والأعماق والساحة والشارع.","All six regions explored: garden, house, lagoon, depths, yard and street."],
"a_trails":["الآثار ظاهرة. كل بوابة تلمع بلون وجهتها.","Trails shown. Each gate glows in its destination colour."],
"th_soon":["سارق","thief"],
"th_steal":["سارق أخد ٣ حبات من المخزن.","A thief took 3 rations from the pantry."],
"th_steal_last":["سارق أخد آخر اللي في المخزن.","A thief took the last of the pantry."],

"recap_thief":["السارق جه","the thief came"],
"recap_took":["السارق أخد","the thief took"],
"recap_ate":["المستعمرة أكلت","the colony ate"],
"recap_empty":["بلا أكل","with no food for"],
"minutes_short":["دقيقة","min"],
"recap_fell":["نزل","fell"],
"recap_rose":["زاد","rose"],
"recap_visits":["زيارات","visits"],
"recap_born":["عاملة جديدة اتولدت","a new worker hatched"],
"recap_born_n":["عاملات جداد اتولدو","new workers hatched"],
"recap_min":["دقيقة من زمن العالم","min of world time"],
"st_yard":["الشارع ورا الساحة. البوابة الشرقية بعد النفق.","The street is past the yard: its east gate."],
"st_street":["البوابة الشرقية للشارع قدامك.","The street's east gate is ahead."],
"th_blocked":["السارق هرب. المخزن سليم.","The thief ran off. The pantry is safe."],
"hunger_short":["الجوع","hunger"],
"lasts":["يكفي","Lasts"],
"hg_empty":["المستعمرة جائعة. المخزن فارغ. اجمع الطعام.","The colony is hungry. The pantry is empty - gather food."],
"hg_low":["المخزن على وشك النفاد. المستعمرة تحتاج إلى طعام.","The pantry is nearly empty. The colony needs food."],
"od_nurse":["الممرضة: الأكل بيخلي اليرقة تكبر أسرع.","Nurse: food makes the larva grow faster."],
"od_gather":["المستعمرة جائعة. الحبة قدامك","The colony is hungry. The crumb is in front of you"],
"od_store":["ضعها في المخزن داخل العش","Store it in the pantry inside the nest"],
"od_queen":["روح للملكة واضغط وضع البيضة","Go to the queen and lay an egg"],
"od_queen_cost":["تكلفة: حصتين","Cost: 2 food"],
"od_queen_done":["الملكة وضعت بيضة. أول عاملة جديدة في الطريق.","The queen laid an egg. Your first new worker is on the way."],
"od_reward":["المخزن كبر. المستعمرة بقت أقوى.","The pantry grew. The colony is stronger."],
"obj_white":["ابحث في البيت عن الأرض البيضاء خلف الثلاجة.","Look for the White Lands behind the fridge, inside the house."],
"obj_pass":["أمّن ممرًّا للهواء حول مروحة المبرّد.","Secure a safe air path around the cooling fan."],
"obj_pass_crumb":["هات فتاتة من الأرض واحشرها تحت المروحة.","Pick up a crumb and wedge it under the fan."],
"obj_full":["وجدتَ الطرق الثلاثة. أعد الأهداف من الدفتر لتجرّب طريقًا آخر.","All three roads found. Replay the goals from the journal to try another."],
"obj_trade":["راقب التبادل السري بين المملكتين داخل الحائط.","Watch the secret trade between two kingdoms inside the wall."],
"watch_now":["تراقب الحائط","Watching the wall"],
"st_escort":["رافق القافلة.","Escort the caravan."],
"obj_posts":["اربط محطتي الشارع، الشرقية والغربية، بأثرك.","Link the street's east and west stations to your trail."],
"obj_cross":["انتظر حتى تعبر قافلتا الجماعتين عند المحطة.","Wait for both groups' columns to cross at the station."],
"obj_feed":["احمل الفطر من الأعماق إلى حضنة المستعمرة الابنة.","Carry fungus from the depths to the daughter colony's brood."],
"obj_root":["اربط الجذر الرطب بالأثر ليصير ملجأً.","Link the damp root to the trail to make a refuge."],
"obj_resin":["اكسب إذن الراتنج من سوق ساحة المخلفات.","Earn a resin permit at the junkyard market."],
"obj_secret":["احفر خطًّا تحت الحافة، واختمه بالراتنج، وانقل الحضنة.","Dig a line under the curb, seal it with resin and move the brood."],
"tagline":["من الجحر إلى ما وراء السور","From the nest to beyond the wall"],
"foot":["بلا إنترنت  ·  لاعب واحد","Offline  ·  Single player"],
"p_regions":["المناطق","Regions"],"p_roads":["الطرق","Roads"],
"end_tag":["إنجاز","Milestone"],
"end_shared":["الطريق المشترك","The Shared Road"],"end_refuge":["الملجأ المستقل","The Independent Refuge"],"end_secret":["الطريق السري","The Secret Road"],
"end_more":["ما زالت في العالم طرق أخرى. تابع الاستكشاف.","Other roads remain. Keep exploring."],
"end_all":["اكتملت الطرق الثلاثة. تجوّل بحرية أو أعد الأهداف من الدفتر.","All three roads found. Roam freely, or replay the goals from the journal."],
"end_go":["تابع","Go on"],
"replay":["أعد الأهداف","Replay goals"],
"replay_sure":["اضغط مجددًا: تُعاد الأهداف ويبقى العالم","Tap again: goals reset, world stays"],
"replay_on":["بدأت جولة جديدة من أهداف الشارع. العالم كما تركته.","New round of street goals. The world is as you left it."],
"n_lay":["حضّن (٢)","Lay (2)"],"n_give":["أطعم","Feed"],"n_visit":["تفقّد","Check"],"n_need":["الملكة","Queen"],
"ch_worker":["عاملة جديدة اتولدت","A new worker hatched"],
"ch_lost_egg":["ضاعت بيضة من الحضنة","An egg was lost from the brood"],
"ch_lost_larva":["ضاعت يرقة من الحضنة","A larva was lost from the brood"],
"ch_lost_cocoon":["ضاعت عذراء من الحضنة","A cocoon was lost from the brood"],
"ch_lost_worker":["عاملة ضاعت في الرحلة","A worker was lost on the trip"],
"sq_short_colony":["المستعمرة ناقصة عاملة، مش الترقية","The colony is short a worker, not the upgrade"],
"od_farm":["المخزن فاضي. ابنِ مزرعة الفطر","The larder is empty. Build the fungus farm"],
"od_trip":["المخزن فاضي. اطلع بعثة وارجع بالغنيمة","The larder is empty. Take an expedition and bring the haul home"],
"od_farm_up":["المزرعة بتكفي بالعافية. طوّرها","The farm only breaks even. Upgrade it"],
"od_short_ants":["المستعمرة ناقصة. حضّن بيضة عند الملكة","The colony is short. Lay an egg at the queen"],
"n_started":["وضعت الملكة بيضة. حجزت الممرضة حصتين من المخزن.","The queen laid an egg. A nurse reserved two rations."],
"n_short":["تحتاج الملكة حصتين. احمل الطعام إلى المخزن.","The queen needs two rations. Bring food to the stores."],
"n_fed":["أكلت اليرقة الفطر. ستنمو الآن بضعف السرعة.","The larva ate the fungus. It now grows twice as fast."],
"n_info_egg":["البيضة دافئة. أحضر فطر الأعماق بعد الفقس لتسريع النمو.","The egg is warm. Bring cave fungus after hatching to speed growth."],
"n_info_larva":["اليرقة تتغذى من حصتها. الفطر يسرّع نموها.","The larva has food. A mushroom speeds up its growth."],
"n_info_cocoon":["تتحرك الشرنقة. العاملة ستخرج إلى الحديقة قريبًا.","The cocoon stirs. A new worker will soon leave for the garden."],
"n_full":["اكتملت حضنة الملكة. العاملات الأربع يستكشفن الحديقة.","Clutch complete. Four new workers are exploring the garden."],
"n_joined":["خرجت عاملة جديدة. ستتعلم الطرق من رفيقاتها.","A new worker emerged. She will learn routes from her sisters."],
"n_queen":["الملكة · حصتان","Queen · 2 food"],"n_workers":["العاملات","Workers"],"n_egg":["بيضة","Egg"],"n_larva":["يرقة","Larva"],"n_cocoon":["شرنقة","Cocoon"],"n_seconds":["ث","s"],
"leaf":["ورقة","Leaf"],"brood":["حضنة","Brood"]
}
