class_name GameConst
extends RefCounted
## Oyun genelindeki sabitler. Sahne yolları, fizik katmanları, renkler, stat anahtarları.

# ---------------- Sahneler ----------------
const SCENE_MAIN_MENU := "res://src/ui/main_menu/main_menu.tscn"
const SCENE_GAME := "res://src/game/game.tscn"
const SCENE_CHARACTER_SELECT := "res://src/ui/character_select/character_select.tscn"
const SCENE_ACHIEVEMENTS := "res://src/ui/achievements/achievements_screen.tscn"
const SCENE_DAILY := "res://src/ui/meta/daily_screen.tscn"
const SCENE_WEEKLY := "res://src/ui/meta/weekly_screen.tscn"
const SCENE_CODEX := "res://src/ui/meta/codex_screen.tscn"
const SCENE_SHELTER := "res://src/ui/meta/shelter_screen.tscn"
const SCENE_LEADERBOARD := "res://src/ui/meta/leaderboard_screen.tscn"
const SCENE_PASS := "res://src/ui/meta/season_pass_screen.tscn"

# ---------------- Fizik katmanları (bit maskeleri) ----------------
# project.godot > layer_names ile aynı sırada.
const LAYER_WORLD := 1          # 1: duvarlar
const LAYER_PLAYER := 2         # 2: oyuncu gövdesi
const LAYER_ENEMY := 4          # 3: düşman gövdeleri
const LAYER_PLAYER_HITBOX := 8  # 4: oyuncunun mermileri / yakın dövüş vuruşları
const LAYER_ENEMY_HITBOX := 16  # 5: düşman mermileri / temas hasarı
const LAYER_PICKUP := 32        # 6: malzeme vb.

# ---------------- Test ----------------
## game.tscn doğrudan çalıştırılınca (CI / F6) başlangıç silahları
const TEST_START_WEAPONS := [["pistol", 1], ["machete", 1], ["molotov", 1], ["bat", 1], ["nailgun", 1], ["dart", 1]]
## Kilitler başarımlarla açılır (src/autoload/achievements.gd)
const TEST_UNLOCK_ALL := false   ## true: tüm kilitler açık (oyunda: Başarımlar > Test anahtarı)

# ---------------- Kurallar ----------------
const MAX_WEAPONS := 6
const MAX_TIER := 4

# ---------------- Nadirlik / tier ----------------
enum Rarity { COMMON, RARE, EPIC, LEGENDARY }

const RARITY_COLORS := [
	Color("e8e6e3"),  # sıradan
	Color("4fa3ff"),  # nadir
	Color("b46cff"),  # epik
	Color("ff4f5e"),  # efsanevi
]
const RARITY_KEYS := ["RARITY_COMMON", "RARITY_RARE", "RARITY_EPIC", "RARITY_LEGENDARY"]

## Silah tier renkleri: I gri, II mavi, III mor, IV kırmızı
const TIER_COLORS := [Color("b8b8c0"), Color("4fa3ff"), Color("b46cff"), Color("ff4f5e")]
const TIER_NUMERALS := ["I", "II", "III", "IV"]

# ---------------- Statlar ----------------
## StatBlock'taki değişken adlarıyla birebir aynı olmalı.
const STAT_KEYS := [
	&"max_hp", &"hp_regen", &"life_steal", &"damage_pct", &"melee_damage", &"ranged_damage",
	&"attack_speed_pct", &"crit_chance", &"attack_range", &"armor", &"dodge",
	&"move_speed_pct", &"luck", &"pickup_range",
]

## Çeviri anahtarları (localization/strings.csv)
const STAT_NAME_KEYS := {
	&"max_hp": "STAT_MAX_HP", &"hp_regen": "STAT_HP_REGEN", &"life_steal": "STAT_LIFE_STEAL",
	&"damage_pct": "STAT_DAMAGE_PCT", &"melee_damage": "STAT_MELEE_DAMAGE",
	&"ranged_damage": "STAT_RANGED_DAMAGE", &"attack_speed_pct": "STAT_ATTACK_SPEED",
	&"crit_chance": "STAT_CRIT_CHANCE", &"attack_range": "STAT_RANGE", &"armor": "STAT_ARMOR",
	&"dodge": "STAT_DODGE", &"move_speed_pct": "STAT_MOVE_SPEED", &"luck": "STAT_LUCK",
	&"pickup_range": "STAT_PICKUP_RANGE",
}

## Yüzde olarak gösterilen statlar ("+%10")
const PERCENT_STATS := [&"life_steal", &"damage_pct", &"attack_speed_pct", &"crit_chance", &"dodge", &"move_speed_pct"]

## Üst sınırlar (yoksa sınırsız)
const STAT_CAPS := {&"dodge": 40.0, &"life_steal": 25.0, &"crit_chance": 100.0}

# ---------------- Görsel palet (yer tutucu şekiller için) ----------------
const COLOR_OUTLINE := Color("2b1d2e")
const COLOR_PLAYER := Color("ffcf4a")
const COLOR_BG := Color("1b1426")
