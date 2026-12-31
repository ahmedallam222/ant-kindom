extends Node
## Two music beds, crossfaded by where the player is.
##
## The beds live in assets/audio/music; SOURCES.md records where they came from, their licence, and
## what was done to them, because neither file loops as shipped.
##
## This node only decides which bed plays and how loud. The short cues that say something happened
## are effects and live in Audio.gd: a four-minute loop heard for an hour becomes wallpaper, and it
## is the cues that keep the sound alive.

const BEDS := {
	'nest': 'res://assets/audio/music/nest_calm.ogg',
	'deep': 'res://assets/audio/music/deep_calm.ogg',
}

# The bed sits under the effects, not beside them. Effects play at -12 dB and the ambience at -22, so
# the music lives at -18: audible on its own, never the loudest thing in a moment that matters.
const LEVEL_DB := -18.0
const SILENT_DB := -80.0
const FADE_PER_SEC := 12.0

var players := {}
var want := ''

func _ready() -> void:
	if DisplayServer.get_name() == 'headless':
		return
	for key: String in BEDS:
		var stream: AudioStream = load(BEDS[key])
		if stream == null:
			continue
		if stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = true
		var p := AudioStreamPlayer.new()
		p.stream = stream
		p.volume_db = SILENT_DB
		p.autoplay = false
		add_child(p)
		players[key] = p

## Which bed this moment wants: the deep bed underground, the nest bed everywhere else.
func bed_for(s: Variant) -> String:
	if s == null:
		return ''
	var is_deep: Variant = s.get('deep')
	if is_deep != null and bool(is_deep):
		return 'deep'
	var atlas: Variant = s.get('atlas')
	if atlas is Dictionary:
		var sea: Variant = atlas.get('sea')
		if sea is Dictionary and bool(sea.get('active', false)):
			return 'deep'
	return 'nest'

func mix_scene(s: Variant, dt: float, quiet: bool) -> void:
	if players.is_empty() or dt <= 0.0 or not is_finite(dt):
		return
	want = '' if quiet else bed_for(s)
	for key: String in players:
		var p: AudioStreamPlayer = players[key]
		var goal: float = LEVEL_DB if key == want else SILENT_DB
		p.volume_db = move_toward(p.volume_db, goal, dt * FADE_PER_SEC * 6.0)
		if key == want and not p.playing and p.volume_db > -60.0:
			p.play()
		elif key != want and p.playing and p.volume_db <= SILENT_DB + 0.01:
			p.stop()

## The bed that is currently audible, for tests and for the report. '' when nothing is playing.
func audible_bed() -> String:
	for key: String in players:
		if (players[key] as AudioStreamPlayer).playing:
			return key
	return ''

func halt() -> void:
	want = ''
	for key: String in players:
		var p: AudioStreamPlayer = players[key]
		p.volume_db = SILENT_DB
		p.stop()
