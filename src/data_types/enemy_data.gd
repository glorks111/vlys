class_name EnemyData
extends Resource
## Düşman türü. Değerler 1. dalga / normal zorluk içindir;
## dalga ve zorluk çarpanları WaveConfig'ten uygulanır.

enum Behavior { CHASER, TANK, SHOOTER, SPLITTER, KAMIKAZE, ELITE, BOSS, SCREAMER, SHIELD, DIGGER, LEECH, GHOST, DOG }

@export var id: StringName = &""
@export var name_key: String = ""
@export var behavior: Behavior = Behavior.CHASER
@export var scene: PackedScene             ## düşman sahnesi (havuzlanır)

@export_group("Statlar")
@export var max_hp: float = 8.0
@export var speed: float = 160.0
@export var contact_damage: float = 1.0
@export var armor: float = 0.0
@export var knockback_resistance: float = 0.0  ## 0..1

@export_group("Doğma")
@export var first_wave: int = 1            ## bu dalgadan itibaren çıkar
@export var last_wave: int = 0             ## 0 = sınırsız
@export var spawn_weight: float = 1.0
@export var group_size: int = 1            ## aynı noktadan kaç tane doğar

@export_group("Ödül")
@export var material_drop: int = 1
@export_range(0.0, 1.0) var drop_chance: float = 1.0

@export_group("Davranış parametreleri")
@export var projectile_damage: float = 1.0
@export var projectile_speed: float = 380.0
@export var attack_cooldown: float = 2.0
@export var preferred_distance: float = 0.0    ## SHOOTER: bu mesafede durur
@export var split_into: EnemyData              ## SPLITTER
@export var split_count: int = 2
@export var explode_radius: float = 0.0        ## KAMIKAZE
@export var explode_damage: float = 0.0
@export var burst_count: int = 10              ## ELITE: halka saldırısındaki mermi sayısı
@export var charge_speed_multiplier: float = 4.5  ## ELITE: hücum hızı çarpanı
@export var boss_kind: StringName = &""        ## BOSS: hangi BossBrain (tanker, bile, butcher, mother, apex)
## BOSS: hedef savaş süresi (sn). Can = oyuncu DPS'i × uptime × bu süre (WaveConfig.boss_hp); max_hp yalnızca yedek.
@export var boss_ttk: float = 45.0

@export_group("Görsel")
@export var species: ZombieVisual.Species = ZombieVisual.Species.RUNNER
@export var color: Color = Color("ff7a6b")
@export var radius: float = 22.0
@export var outline_width: float = 3.0
