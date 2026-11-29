extends RefCounted
## v303: immutable drop-only cosmetic roll. No gameplay RNG is consumed.
const PRISMATIC_ODDS: int = 4096
const ELIGIBLE_QUALITIES: Array[String] = ["normal","magic","rare","set","unique"]
const PALETTE: Array[Color] = [
	Color("ffffff"),Color("e95061"),Color("e89a52"),Color("e7ca63"),
	Color("91d663"),Color("46c69d"),Color("55d9e6"),Color("5593eb"),
	Color("8c70e8"),Color("c35bd8"),Color("ec83b6"),Color("b1a9c2")
]
const DIGITS: String = "0123456789ab"
const EFFECT_NAMES: Array[String] = ["Glow","Pulse","Arcs","Motes","Zigzag","Ribbons","Sparks","Soft flare"]

static func eligible(quality: String,slot: String) -> bool:
	return quality in ELIGIBLE_QUALITIES and slot!="none"

static func digest(identity: String,domain: String) -> PackedByteArray:
	return ("ghostgirl-v303:"+domain+":"+identity).sha256_buffer()

static func ticket(identity: String,domain: String) -> int:
	var b: PackedByteArray = digest(identity,domain)
	return int(b[0])*16777216+int(b[1])*65536+int(b[2])*256+int(b[3])

static func palette_code(identity: String) -> String:
	var result: String = ""
	for i in range(6):
		result+=DIGITS.substr(ticket(identity,"dot:"+str(i))%PALETTE.size(),1)
	return result

static func valid_code(code: String) -> bool:
	if code.length()!=6:
		return false
	for i in range(6):
		if not DIGITS.contains(code.substr(i,1)):
			return false
	return true

static func matched(code: String) -> bool:
	return valid_code(code) and code==code.substr(0,1).repeat(6)

static func roll(identity: String,quality: String,slot: String,code: String) -> int:
	if not eligible(quality,slot):
		return 0
	if ticket(identity,"prismatic-drop-v304")%PRISMATIC_ODDS!=0:
		return 0
	return 1+ticket(identity,"effect-category")%EFFECT_NAMES.size()

static func colors(code: String,identity: String) -> Array[Color]:
	var out: Array[Color] = []
	if not valid_code(code):
		return out
	for i in range(6):
		var family: int = DIGITS.find(code.substr(i,1))
		var ink: Color = PALETTE[family]
		if family!=0:
			var variation: float = float(ticket(identity,"dot-shade:"+str(i))%101)/100.0
			ink=ink.darkened(0.06*(1.0-variation)).lightened(0.08*variation)
		out.append(ink)
	return out
