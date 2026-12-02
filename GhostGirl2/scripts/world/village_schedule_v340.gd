extends RefCounted
## Shared session clock. Time advances during active gameplay, not menus.
const PHASE_SECONDS: float = 180.0
const PHASE_NAMES = ["Morning", "Working hours", "Evening", "Quiet hours"]
const LOCATIONS = {
	"Edrin": ["lanternhaven", "lanternhaven_west_workshop", "lanternhaven", "lanternhaven_west_workshop"],
	"Yselle": ["lanternhaven", "lanternhaven_fletcher_lodge", "lanternhaven", "lanternhaven_east_house"],
	"Mirelle": ["lanternhaven_east_house", "lanternhaven_apothecary", "lanternhaven", "lanternhaven_east_house"],
	"Vesper": ["lanternhaven", "lanternhaven_merchant_home", "lanternhaven", "lanternhaven_merchant_home"]
}
static func phase_at(seconds: float) -> int:
	return posmod(floori(maxf(0.0, seconds) / PHASE_SECONDS), PHASE_NAMES.size())

static func location_for(resident: String, phase: int) -> String:
	if not LOCATIONS.has(resident):
		return ""
	return str(LOCATIONS[resident][posmod(phase, PHASE_NAMES.size())])

static func present(resident: String, room: String, phase: int) -> bool:
	var destination: String = location_for(resident, phase)
	return destination.is_empty() or destination == room
