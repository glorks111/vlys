class_name GameFeel
## Vuruş hissi kısayolları. Durum Audio otoyüklemesinde tutulur (statik referans yok).


## duration: gerçek zaman (sn). Ağır vuruşlarda (elit/boss öldürme, oyuncu hasarı) kullanılır.
static func hitstop(duration: float, scale: float = 0.05) -> void:
	Audio.hitstop(duration, scale)
