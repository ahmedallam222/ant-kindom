extends RefCounted
# Every key is h_ prefixed. Action labels (h_tug .. h_flag) stay within 7 characters in both languages.
const TXT={
'h_tug':['اسحب','Tug'],'h_crumb':['فتات','Crumb'],'h_pave':['افرش','Pave'],'h_line':['مدّ خيط','Line'],'h_chip':['اكسر','Chip'],
'h_cover':['غطِّ','Cover'],'h_mark':['علّم','Mark'],'h_wedge':['ثبّت','Wedge'],'h_flag':['راية','Flag'],
'h_carpet':['السجادة تتنفس: حافتها ترتفع وتهبط. حين تعلو الشفرة اختبئ في ثنية أو اعبر وقت الهدوء.','The rug breathes. When the vacuum roars, shelter in a fold or cross while it rests.'],
'h_fold':['الثنية حمتك: التيار يمرّ فوقك ولا يلتقطك.','The fold shields you. The vacuum sweeps over and cannot reach you.'],
'h_thread':['خيط الطاولة علق في الفرشاة وتعطلت المكنسة.','Your table thread snagged the brush. The vacuum is jammed.'],
'h_pulse':['خنفساء الملعقة عالقة في العسل وتنبض بساقها. افرش فتاتًا تحتها.','A spoon beetle is stuck in honey, pulsing with one leg. Lay crumbs for a floor.'],
'h_freed':['حرّرت الخنفساء. تذكّرك وتمضي إلى مخبئها.','You freed the beetle. It remembers you and heads for its hideout.'],
'h_crowd':['الخنفساء خرجت بجهد الجماعة، لا فضل لك فيها.','The beetle got out through the crowd, not through you.'],
'h_trade':['تبادل سري! قافلتان تتبادلان السكر والماء داخل الحائط في الاتجاهين.','Secret swap! Two colonies trade sugar and water inside the wall, both ways.'],
'h_vent':['انفتحت فتحة جانبية بعدما أزاحت الخنفساء السدادة.','The beetle shoved the stopper aside. A side vent is open.'],
'h_fan':['مروحة المبرّد تدور وتتوقف بالتناوب. تيارها يقطع الروائح.','The cooling fan cycles on and off. Its draft wipes out scent roads.'],
'h_white':['الأرض البيضاء: سكر بلا ماء ولا بروتين، فلا تُربّى يرقة. الأثر يتجه شرقًا إلى ساحة المخلفات: اخرج من الباب الشرقي واتبع الشارع.','White land: sugar alone cannot raise brood. Tracks lead to the junkyard: leave by the east door and follow the street.'],
'h_prints':['آثار أقدام تبتعد عن الطعام نحو الركن.','Footprints lead away from the food, towards the corner.'],
'h_hive':['خلية ناجية جافة. تركوا الوفرة لأن المروحة قطعت الماء والبروتين.','A dry survivor hive. They left plenty because the fan cut water and protein.'],
'h_pass':['ثبّتّ طريقًا حول المروحة. يمكن للقوافل المرور بأمان.','You secured a path around the fan. Convoys can pass safely.'],
'h_tied':['ربطت الخيط عند الممر. المكنسة التالية ستعلق به.','Thread tied across the lane. The next sweep will snag on it.'],
'h_took':['حملت فتاتًا. ثبّت به أو افرشه.','Crumb in jaws. Use it as a wedge or a floor.'],
'h_layer':['طبقة فتات فوق العسل. تحتاج طبقة أخرى.','First crumb layer down. One more.'],
'h_covered':['غطيت الفتحة الجانبية بالورقة. تيار الهواء تحوّل، فالظلال أوضح.','Paper over the side vent. The draft shifts and the shadows sharpen.'],
'h_swap_ok':['تركت علامة مملكتك. ستتاجر القافلتان معنا.','You left your mark. The convoys will trade with us.'],
'h_swap_bad':['العلامة أغضبت الحرّاس. ابتعد عن الشقوق.','The mark angered the guards. Stay away from the slits.'],
'h_nip':['عضّة حارس!','A guard nipped you!'],
'h_flagged':['علّقت راية رائحة خلف المروحة.','Scent flag planted behind the fan.'],
'h_hit':['ضربة! ابتعد وتدحرج.','Hit! Back off and roll.'],
'h_lost':['ضعت لحظة. وجدت مخرجًا جانبيًا آمنًا.','Lost for a moment. A safe side exit led you out.']
}
