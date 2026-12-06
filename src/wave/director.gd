class_name Director
extends RefCounted
## Uyarlanabilir zorluk yönetmeni (AI Director). Sabit eğri tek başına yetmez: zayıf başlangıçla
## orta dalgalarda boğulan oyuncu ile build'i oturup geç dalgalarda "ölümsüz" gezen oyuncu aynı sayılarla
## dengelenemez. Yönetmen oyuncunun o anki performansını ölçer ve baskıyı sınırlı bir aralıkta ayarlar:
##
##   ölçüm  : can oranı (yumuşatılmış) + düşmanların doğduktan sonra kaç saniyede öldüğü (TTK, yumuşatılmış)
##   üstünlük d ∈ [-1, 1]: canı dolu ve zombileri çok hızlı eritiyorsa +, canı azalıyorsa -
##   hedef  : I = 1 + d * (d > 0 ? yukarı_pay : aşağı_pay); yukarı pay ilk dalgalarda 0'dan başlar (yeni oyuncu cezalanmaz)
##   etki   : yeni düşman canı * (1 + (I-1)*hp_payı), doğma hızı * (1 + (I-1)*doğma_payı);
##            malzeme düşme ihtimali doğma artışıyla bölünür (daha çok zombi = daha çok malzeme kartopu olmasın)
##   hız    : yükselirken yavaş, düşerken hızlı (oyuncu zor anda çabuk nefes alır)
## Ayarlar: data/difficulty/wave_config.tres ("Yönetmen" grubu)

var intensity: float = 1.0
var _hp_ema: float = 1.0
var _ttk_ema: float = -1.0
var _cfg: WaveConfig
var _wave: int = 1
var _tick: float = 0.0


func setup(cfg: WaveConfig) -> void:
	_cfg = cfg


func wave_start(wave: int) -> void:
	_wave = wave
	intensity = lerpf(intensity, 1.0, _cfg.director_wave_reset)   # her dalga yarı yolda toparlanır
	_ttk_ema = -1.0


func on_kill(ttk: float) -> void:
	if _ttk_ema < 0.0:
		_ttk_ema = ttk
	else:
		_ttk_ema = lerpf(_ttk_ema, ttk, 0.04)   # ~25 öldürmelik kayan ortalama


func update(delta: float, player: Player) -> void:
	if _cfg == null or not _cfg.director_enabled or player == null:
		return
	var hp_ratio := player.hp / maxf(player.max_hp, 1.0)
	_hp_ema = lerpf(_hp_ema, hp_ratio, clampf(delta / _cfg.director_hp_smoothing, 0.0, 1.0))
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 0.5
	var target := 1.0 + dominance() * (_cfg.director_max_boost * up_share() if dominance() > 0.0 else _cfg.director_max_relief)
	var step := (_cfg.director_rise_per_sec if target > intensity else _cfg.director_fall_per_sec) * 0.5
	intensity = move_toward(intensity, target, step)


## İlk dalgalarda yukarı ayar kapalı, director_full_wave'e kadar açılır
func up_share() -> float:
	return clampf(float(_wave - 2) / float(maxi(_cfg.director_full_wave - 2, 1)), 0.0, 1.0)


## -1 (zorlanıyor) .. +1 (eziyor)
func dominance() -> float:
	var hp_s := clampf((_hp_ema - _cfg.director_hp_ok) / (1.0 - _cfg.director_hp_ok), -1.0, 1.0)
	if _ttk_ema < 0.0:
		return minf(hp_s, 0.0)
	var ttk_s := clampf((_cfg.director_ttk_target - _ttk_ema) / _cfg.director_ttk_span, -1.0, 1.0)
	var avg := hp_s * 0.65 + ttk_s * 0.35   # uzun süre dolu can = rahat (kaçarak oynayan yakın dövüşçüde TTK yanıltır)
	return minf(hp_s, avg) if hp_s < 0.0 else avg


func hp_mult() -> float:
	return maxf(1.0 + (intensity - 1.0) * _cfg.director_hp_share, 0.5)


func spawn_mult() -> float:
	return maxf(1.0 + (intensity - 1.0) * _cfg.director_spawn_share, 0.5)


func debug_text() -> String:
	return "yönetmen %.2f (can %.0f%% ttk %.1f)" % [intensity, _hp_ema * 100.0, _ttk_ema]
