extends Node
## Global sinyal otobüsü (Event Bus).
## Sistemler birbirini doğrudan tanımak yerine buradaki sinyallerle haberleşir.
## Örn: düşman ölünce Events.enemy_killed yayılır; HUD, ses, başarım sistemi bağımsız dinler.

@warning_ignore_start("unused_signal")

# --- Dalga akışı ---
signal wave_started(wave: int, duration: float)
signal wave_timer_changed(time_left: float)
signal wave_finished(wave: int)

# --- Oyuncu ---
signal player_health_changed(current: float, maximum: float)
signal player_damaged(amount: float)
signal player_died
signal player_revived

# --- Ekonomi / ilerleme ---
signal materials_changed(amount: int)
signal xp_changed(current: float, required: float, level: int)
signal level_up(new_level: int)
signal weapons_changed
signal stats_changed
signal bank_changed(amount: int)

# --- Savaş ---
signal enemy_killed(enemy: Node2D, at_position: Vector2)
signal boss_spawned(enemy: Node2D)
signal boss_phase_started(wave: int)   ## boss dalgasında süre bitti: boss geliyor, sayaç durur
signal rage_changed(value: float, max_value: float)
signal combo_changed(count: int)
signal dash_changed(ratio: float)
signal damage_dealt(at_position: Vector2, amount: int, is_crit: bool)

# --- Hissiyat (juice) ---
signal screen_shake_requested(strength: float, duration: float)

# --- Genel ---
signal game_paused(paused: bool)
signal run_ended(victory: bool)
signal settings_changed

@warning_ignore_restore("unused_signal")
