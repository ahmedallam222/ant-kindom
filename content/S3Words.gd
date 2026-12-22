extends RefCounted
# S3 · Open-world biomes, day/night cycle, human interventions, and combat cues. [Arabic, English].
const TXT := {
	# Biomes
	'bio_garden': ['الحديقة', 'Garden'],
	'bio_wilds': ['البراري', 'Wilds'],
	'bio_lagoon': ['البحيرة', 'Lagoon'],
	'bio_river': ['النهر', 'River'],
	'bio_desert': ['الصحراء', 'Desert'],
	'bio_forest': ['الغابة', 'Forest'],

	# Day/night phases
	'phase_dawn': ['الفجر', 'Dawn'],
	'phase_day': ['النهار', 'Day'],
	'phase_dusk': ['الغسق', 'Dusk'],
	'phase_night': ['الليل', 'Night'],

	# Challenge tiers
	'calm': ['هادئ', 'Calm'],
	'balanced': ['متوازن', 'Balanced'],
	'harsh': ['قاسٍ', 'Harsh'],

	# Human interventions & telegraphs
	'ev_giant_step': ['خطوة عملاقة', 'Giant step'],
	'ev_hose_spray': ['رذاذ خرطوم', 'Hose spray'],
	'ev_picnic_drop': ['سقوط طعام النزهة', 'Picnic drop'],
	'ev_warn': ['تحذير! ابتعد عن الظل.', 'Warning! Move out of the shadow.'],
	'ev_active': ['خطر نشط الآن.', 'Hazard active now.'],

	# River clues & hazards
	'rv_current': ['تيار قوي يجرف نحو الشرق.', 'A strong current pulls eastward.'],
	'rv_falls': ['هدير الشلال عند نهاية النهر.', 'The waterfall roars at the river bend.'],
	'rv_raft': ['طوف من الخشب يعبر بك التيار.', 'A driftwood raft carries you across the stream.'],

	# Desert clues & hazards
	'ds_heat': ['حرارة الظهيرة تستنزف طاقتك خارج الظل.', 'Midday heat drains your energy outside shade.'],
	'ds_shade': ['الظل البارد يحميك من الشمس.', 'Cool shade shields you from the sun.'],
	'ds_oasis': ['واحة صغيرة تعيد إليك الماء والطاقة.', 'A small oasis restores water and energy.'],
	'ds_antlion': ['قمع أسد النمل يسحبك نحو المركز.', 'An antlion funnel pulls you toward the center.'],
	'ds_scorpion': ['عقرب الليل يجوب الرمال بعد الغسق.', 'A night scorpion patrols the sand after dusk.'],

	# Forest clues & hazards
	'fr_canopy': ['جسر الجذع يعلو فوق أرض الغابة.', 'The fallen-log bridge crosses high above the forest floor.'],
	'fr_glow': ['فطريات مضيئة تهدي طريقك في الظلام.', 'Glowing fungi light your path in the dark.'],
	'fr_resin': ['قطرة راتنج كهرماني تلمع على الجذر.', 'An amber resin drop gleams on the root.'],
	'fr_wolf': ['عنكبوت ذئبي يتربص في الغابة ليلاً.', 'A wolf spider stalks the forest at night.'],

	# Combat cues
	'cb_fast': ['ضربة سريعة', 'Fast strike'],
	'cb_tactical': ['ضربة تكتيكية', 'Tactical strike'],
	'cb_rally': ['نداء المساندة', 'Rally call'],
	'cb_dodge': ['تفادٍ', 'Dodge'],
}
