class_name UiFonts
extends RefCounted
## Oyunun yazı tipleri (SIL OFL, assets/fonts/LICENSE.md):
##  TITLE  = Anton (kalın, dar başlık/logo)
##  UI     = Oswald SemiBold (butonlar, metinler; tüm temanın varsayılanı)
##  STENCIL= Black Ops One (askeri şablon vurgular)

const TITLE := preload("res://assets/fonts/Anton-Regular.ttf")
const UI := preload("res://assets/fonts/Oswald-SemiBold.ttf")
const STENCIL := preload("res://assets/fonts/BlackOpsOne-Regular.ttf")


## Harf aralıklı varyasyon (alt başlıklar, buton yazıları)
static func spaced(base: Font, glyph_spacing: int) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = base
	f.spacing_glyph = glyph_spacing
	return f
