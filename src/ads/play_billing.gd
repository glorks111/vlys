class_name PlayBilling
extends Node
## Google Play satın alma: Products'taki bütün ürünler (Reklamları Kaldır, Başlangıç Paketi, Sezon Bileti, elmas paketleri).
## Resmi Godot Google Play Billing eklentisinin Android tekiline doğrudan bağlanır; eklenti CI'da
## indirilir (.github/workflows/web-build.yml), repoda yoktur. Web'de/eklentisiz derlemede available() false.
## Akış: satın alındı -> Products.grant (jeton başına bir kez) -> tüketilir ürünse consumePurchase, değilse acknowledge.
## Her açılışta Play'den satın alımlar sorgulanır: tüketilmemiş (yarım kalmış) satın alımlar o an ödüllendirilir;
## telefon değişse / oyun silinip kurulsa da reklamsızlık geri gelir; iade edilirse kalkar.

const REMOVE_ADS_ID := "remove_ads"
const SINGLETON := "GodotGooglePlayBilling"
const PURCHASED := 1   ## PurchaseState.PURCHASED
const PENDING := 2

signal changed   ## fiyat / durum / satın alma değişti (arayüz yenilensin)

var _b: Object
var connected := false
var price := ""            ## Reklamları Kaldır fiyatı (eski arayüz için)
var prices := {}           ## ürün kimliği -> Play'in gösterdiği fiyat (ör. "₺49,99")
var status := "-"          ## tanı (Ayarlar > Reklam durumu)
var pending := false       ## ödeme bekliyor (ör. nakit ödeme)
var _retry := 0


static func available() -> bool:
	return OS.has_feature("android") and Engine.has_singleton(SINGLETON)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_b = Engine.get_singleton(SINGLETON)
	_b.call("initPlugin")
	_b.connect("connected", _on_connected)
	_b.connect("disconnected", _on_disconnected)
	_b.connect("connect_error", _on_connect_error)
	_b.connect("query_product_details_response", _on_details)
	_b.connect("query_purchases_response", _on_purchases)
	_b.connect("on_purchase_updated", _on_purchase_updated)
	_b.connect("acknowledge_purchase_response", _on_ack)
	_b.connect("consume_purchase_response", _on_consume)
	_connect_service()


func _connect_service() -> void:
	status = "bağlanıyor"
	_b.call("startConnection")


func _on_connected() -> void:
	connected = true
	_retry = 0
	status = "bağlı"
	print("[Vlys] Play Billing: bağlandı")
	_b.call("queryProductDetails", Products.all_ids(), "inapp")
	refresh_purchases()


func _on_disconnected() -> void:
	connected = false
	status = "bağlantı koptu"
	_schedule_reconnect()


func _on_connect_error(code: int, msg: String) -> void:
	connected = false
	status = "bağlanamadı (kod %d)" % code
	print("[Vlys] Play Billing: bağlanamadı %d %s" % [code, msg])
	_schedule_reconnect()


func _schedule_reconnect() -> void:
	_retry += 1
	if _retry > 5:
		return
	get_tree().create_timer(5.0 * _retry, true, false, true).timeout.connect(_connect_service)
	changed.emit()


func refresh_purchases() -> void:
	if connected:
		_b.call("queryPurchases", "inapp", false)


func _on_details(r: Dictionary) -> void:
	if int(r.get("response_code", -1)) != 0:
		status = "ürün sorgusu hata (kod %s)" % str(r.get("response_code"))
		changed.emit()
		return
	for d in r.get("product_details", []):
		if not d is Dictionary:
			continue
		var offers = d.get("one_time_purchase_offer_details_list")
		if offers is Array and not offers.is_empty():
			prices[String(d.get("product_id", ""))] = String(offers[0].get("formatted_price", ""))
	price = String(prices.get(REMOVE_ADS_ID, ""))
	var missing := PackedStringArray()
	for u in r.get("unfetched_products", []):
		if u is Dictionary:
			missing.append(String(u.get("product_id", "")))
	status = "hazır %d ürün" % prices.size() + (" | Play Console'da yok: %s" % ", ".join(missing) if not missing.is_empty() else "")
	print("[Vlys] Play Billing: %s" % status)
	changed.emit()


## Açılışta / geri yüklemede: sahip olunan satın alımlar
func _on_purchases(r: Dictionary) -> void:
	if int(r.get("response_code", -1)) != 0:
		return
	var owned := _handle(r.get("purchases", []))
	# Play "sahip değil" diyorsa (iade) ve reklamsızlık satın almadan geldiyse kaldır
	if not owned and SaveManager.meta.get("ad_free_src", "") == "play":
		SaveManager.meta["ad_free"] = false
		SaveManager.meta.erase("ad_free_src")
		SaveManager.save_meta()
		print("[Vlys] Play Billing: reklamsızlık kaldırıldı (satın alım yok/iade)")
	changed.emit()


func _on_purchase_updated(r: Dictionary) -> void:
	var code := int(r.get("response_code", -1))
	if code == 0:
		_handle(r.get("purchases", []))
	elif code == 7:   # ITEM_ALREADY_OWNED: zaten alınmış -> geri yükle
		refresh_purchases()
	elif code == 1:
		status = "satın alma iptal"
	else:
		status = "satın alma hata (kod %d)" % code
	changed.emit()


## Satın alımları işler (ödül + tüketme/onay); reklamsızlık sahibi mi döndürür.
func _handle(purchases: Array) -> bool:
	var owned := false
	pending = false
	for p in purchases:
		if not p is Dictionary:
			continue
		var st := int(p.get("purchase_state", 0))
		if st == PENDING:
			pending = true
			continue
		if st != PURCHASED:
			continue
		var token := String(p.get("purchase_token", ""))
		var consume := false
		for id in Array(p.get("product_ids", [])):
			var pid := String(id)
			if pid == REMOVE_ADS_ID:
				owned = true
				if not Ads.ad_free():
					print("[Vlys] Play Billing: Reklamları Kaldır satın alındı")
				SaveManager.meta["ad_free_src"] = "play"
			Products.grant(pid, token)
			if Products.is_consumable(pid):
				consume = true
		if consume:   # elmas / sezon bileti: tüketilmezse yeniden alınamaz
			_b.call("consumePurchase", token)
		elif not bool(p.get("is_acknowledged", false)):   # 3 gün içinde onaylanmazsa Google iade eder
			_b.call("acknowledgePurchase", token)
	if owned:
		Ads.on_ad_free()
	return owned


func _on_consume(r: Dictionary) -> void:
	print("[Vlys] Play Billing: tüketildi %s" % str(r.get("response_code")))


func _on_ack(r: Dictionary) -> void:
	print("[Vlys] Play Billing: onay %s" % str(r.get("response_code")))


## Satın alma ekranını açar (sonuç on_purchase_updated ile gelir).
func buy(id: String = REMOVE_ADS_ID) -> bool:
	if not connected or String(prices.get(id, "")) == "":
		return false
	var r: Dictionary = _b.call("purchase", id, "", "", false)
	if int(r.get("response_code", 0)) != 0:
		status = "satın alma açılamadı (kod %s)" % str(r.get("response_code"))
		changed.emit()
		return false
	return true
