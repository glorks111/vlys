class_name Sfx
## Ses efekti ve müzik kayıt defteri. Dosyalar tools/gen_audio.py ile üretilir (assets/audio).
## Kullanım: Sfx.play(&"explosion")  ·  Sfx.music(&"game")

const SFX_PATH := "res://assets/audio/sfx/%s.wav"
const MUSIC_PATH := "res://assets/audio/music/%s.ogg"

## Ses başına taban seviye (dB): sık çalınanlar kısık, önemli anlar yüksek
const LEVELS := {
	&"shot_pistol": -11.0, &"shot_smg": -14.0, &"shot_shotgun": -9.0, &"shot_sniper": -8.0, &"shot_revolver": -9.0,
	&"shot_nail": -12.0, &"shot_rocket": -8.0, &"shot_bow": -9.0, &"shot_dart": -11.0, &"flame": -14.0, &"throw": -10.0,
	&"glass": -10.0, &"swing": -12.0, &"swing_heavy": -10.0, &"chainsaw": -15.0, &"hit_flesh": -16.0, &"hit_metal": -10.0,
	&"crit": -11.0, &"zombie_die_1": -13.0, &"zombie_die_2": -13.0, &"zombie_die_3": -13.0, &"splat": -14.0,
	&"scream": -6.0, &"bark": -8.0, &"boss_roar": -2.0, &"explosion": -4.0, &"car_crash": -4.0, &"player_hurt": -4.0,
	&"dash": -7.0, &"ulti": -3.0, &"shield": -9.0, &"heal": -8.0, &"pickup": -15.0, &"buy": -6.0, &"deny": -8.0,
	&"level_up": -5.0, &"wave_start": -5.0, &"wave_end": -6.0, &"boss_warning": -4.0, &"game_over": -4.0,
	&"victory": -4.0, &"combo": -7.0,
}

## Silah ailesi -> atış sesi
const SHOT := {
	&"pistol": &"shot_pistol", &"revolver": &"shot_revolver", &"smg": &"shot_smg", &"shotgun": &"shot_shotgun",
	&"sniper": &"shot_sniper", &"rocket": &"shot_rocket", &"bow": &"shot_bow", &"crossbow": &"shot_bow",
	&"flamethrower": &"flame", &"dart": &"shot_dart", &"nailgun": &"shot_nail", &"molotov": &"throw",
	&"assault_rifle": &"shot_smg", &"grenade_launcher": &"shot_rocket", &"slingshot": &"throw", &"syringe_gun": &"shot_dart",
	&"taser": &"shot_nail", &"acid_sprayer": &"flame", &"dynamite": &"throw", &"hunting_rifle": &"shot_sniper",
}
const HEAVY_MELEE := [&"hammer", &"axe", &"bat", &"spiked_bat", &"scythe", &"wrench", &"cleaver", &"pickaxe", &"skateboard", &"pitchfork"]

static var _pickup_chain: int = 0
static var _pickup_last_ms: int = 0


static func stream(name: StringName) -> AudioStream:
	var cache: Dictionary = Audio.sfx_cache
	if not cache.has(name):
		var path := SFX_PATH % name
		cache[name] = load(path) if ResourceLoader.exists(path) else null
	return cache[name]


static func play(name: StringName, db_offset: float = 0.0, pitch: float = 1.0, variance: float = 0.08) -> void:
	Audio.play_sfx(stream(name), float(LEVELS.get(name, -6.0)) + db_offset, variance, pitch)


## Silah atışı / savuruşu
static func weapon_fire(family: StringName, melee: bool) -> void:
	if melee:
		if family == &"chainsaw" or family == &"drill":
			play(&"chainsaw")
		else:
			play(&"swing_heavy" if family in HEAVY_MELEE else &"swing")
		return
	play(SHOT.get(family, &"shot_pistol"))


## Malzeme toplama: art arda toplandıkça perde yükselir (tatmin edici "tıngırtı" zinciri)
static func pickup() -> void:
	var now := Time.get_ticks_msec()
	_pickup_chain = _pickup_chain + 1 if now - _pickup_last_ms < 350 else 0
	_pickup_last_ms = now
	var semis := float(mini(_pickup_chain, 14))
	play(&"pickup", 0.0, pow(2.0, semis / 12.0), 0.0)


static func zombie_death() -> void:
	play([&"zombie_die_1", &"zombie_die_2", &"zombie_die_3"].pick_random())


static func music(name: StringName) -> void:
	var path := MUSIC_PATH % name
	if not ResourceLoader.exists(path):
		return
	var s := load(path)
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	print("[Vlys] Müzik: %s" % name)
	Audio.play_music(s)
