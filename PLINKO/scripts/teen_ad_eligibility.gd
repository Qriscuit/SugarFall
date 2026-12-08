extends RefCounted
## Local ad eligibility from a self-attested age band and a known market.
const CONFIG_PATH = "res://data/teen_ad_eligibility.json"
const MARKET_LABELS = {
	"BR": "Brazil",
	"DE": "Germany",
	"IN": "India",
	"ID": "Indonesia",
	"JP": "Japan",
	"NL": "Netherlands",
	"KR": "South Korea",
	"SE": "Sweden",
	"US": "United States",
}
const MINIMUM_AGE_BY_BAND = {
	"under_13": 0,
	"13": 13,
	"14": 14,
	"15": 15,
	"16": 16,
	"17": 17,
	"18_plus": 18,
}

static func markets() -> Dictionary:
	return MARKET_LABELS.duplicate()

static func read_config() -> Dictionary:
	if not FileAccess.file_exists(CONFIG_PATH):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(CONFIG_PATH))
	return parsed if parsed is Dictionary else {}

static func attest_birth_month(year: int, month: int, today: Dictionary = {}) -> Dictionary:
	var entry = _local_date(today)
	if entry.is_empty() or year < 1 or month < 1 or month > 12:
		return {}
	if year > entry.year or (year == entry.year and month > entry.month):
		return {}
	# Use the latest possible birthday until the supplied month guarantees the age.
	var birthday_pending = month > entry.month or (month == entry.month and entry.day < _days_in_month(year, month))
	var minimum_age = entry.year - year - int(birthday_pending)
	var band = "under_13"
	if minimum_age >= 18:
		band = "18_plus"
	elif minimum_age >= 13:
		band = str(minimum_age)
	return {"age_band": band, "attested_on": "%04d-%02d-%02d" % [entry.year, entry.month, entry.day]}

static func attestation_valid(attestation: Dictionary, today: Dictionary = {}, max_age_days: int = 0) -> bool:
	if attestation.size() != 2 or not MINIMUM_AGE_BY_BAND.has(attestation.get("age_band")) or max_age_days < 0:
		return false
	var entered_on = attestation.get("attested_on")
	if not entered_on is String:
		return false
	var iso_date = RegEx.create_from_string(r"\A([0-9]{4})-([0-9]{2})-([0-9]{2})\z").search(entered_on)
	if not iso_date:
		return false
	var entry = _local_date({
		"year": iso_date.get_string(1).to_int(),
		"month": iso_date.get_string(2).to_int(),
		"day": iso_date.get_string(3).to_int(),
	})
	var current = _local_date(today)
	if entry.is_empty() or current.is_empty():
		return false
	var days_elapsed = (Time.get_unix_time_from_datetime_dict(current) - Time.get_unix_time_from_datetime_dict(entry)) / 86400.0
	return days_elapsed >= 0.0 and (max_age_days == 0 or days_elapsed <= max_age_days)

static func evaluate(attestation: Dictionary, market: String, ump_ready: bool, config: Variant = null, today: Dictionary = {}) -> Dictionary:
	if not attestation_valid(attestation, today):
		return _decision("blocked", "invalid_attestation")
	var country = market.strip_edges().to_upper()
	if not MARKET_LABELS.has(country):
		return _decision("blocked", "unknown_market")
	var rules = read_config() if config == null else config
	if not rules is Dictionary:
		return _decision("blocked", "invalid_config")
	var configured_markets = rules.get("market_rules")
	if not configured_markets is Dictionary or not configured_markets.has(country):
		return _decision("blocked", "market_unconfigured")
	var minimum = configured_markets[country]
	if minimum != null and not _valid_teen_minimum(minimum):
		return _decision("blocked", "invalid_market_rule")
	var age: int = MINIMUM_AGE_BY_BAND[attestation.age_band]
	if age < 13:
		return _decision("blocked", "under_13")
	if age >= 18:
		return _decision("adult", "allowed" if ump_ready else "ump_not_ready", ump_ready, ump_ready)
	if minimum == null:
		return _decision("blocked", "teen_market_unreviewed")
	if age < minimum:
		return _decision("blocked", "below_market_minimum")
	var approved = rules.get("teen_rewarded_allowlist")
	if not approved is Array or not approved.has(country):
		return _decision("blocked", "teen_market_not_allowlisted")
	return _decision("teen_restricted", "allowed" if ump_ready else "ump_not_ready", ump_ready)

static func _decision(treatment: String, reason: String, rewarded: bool = false, interstitial: bool = false) -> Dictionary:
	return {"treatment": treatment, "reason": reason, "rewarded": rewarded, "interstitial": interstitial}

static func _valid_teen_minimum(value: Variant) -> bool:
	return (value is int or value is float) and value >= 13 and value <= 17 and value == floorf(value)

static func _local_date(date: Dictionary) -> Dictionary:
	var candidate = Time.get_date_dict_from_system() if date.is_empty() else date
	var year = candidate.get("year")
	var month = candidate.get("month")
	var day = candidate.get("day")
	if not year is int or not month is int or not day is int:
		return {}
	if year < 1 or year > 9999 or month < 1 or month > 12 or day < 1 or day > _days_in_month(year, month):
		return {}
	return {"year": year, "month": month, "day": day}

static func _days_in_month(year: int, month: int) -> int:
	if month == 2:
		var leap_year = year % 4 == 0 and (year % 100 != 0 or year % 400 == 0)
		return 29 if leap_year else 28
	return 30 if month in [4, 6, 9, 11] else 31
