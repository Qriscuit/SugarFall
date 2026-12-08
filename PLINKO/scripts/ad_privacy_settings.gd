extends RefCounted

const Eligibility = preload("res://scripts/teen_ad_eligibility.gd")
const SETTINGS_PATH = "user://ad_privacy.cfg"
const SECTION = "ad_privacy"
const MAX_ATTESTATION_DAYS = 365

var market: String = ""
var attestation: Dictionary = {}
var saved: bool = false

func load_settings() -> void:
	market = ""
	attestation = {}
	saved = false
	var config = ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK or config.get_value(SECTION, "version", 0) != 1:
		return
	if config.get_value(SECTION, "skipped", false) == true:
		saved = true
		return
	var stored_market = config.get_value(SECTION, "market", "")
	var stored_attestation = {
		"age_band": config.get_value(SECTION, "age_band", ""),
		"attested_on": config.get_value(SECTION, "attested_on", ""),
	}
	if stored_market is String and Eligibility.markets().has(stored_market) and Eligibility.attestation_valid(stored_attestation, {}, MAX_ATTESTATION_DAYS):
		market = stored_market
		attestation = stored_attestation
		saved = true

func treatment() -> String:
	if not Eligibility.attestation_valid(attestation, {}, MAX_ATTESTATION_DAYS):
		return "blocked"
	return Eligibility.evaluate(attestation, market, false).treatment

func save_choice(selected_market: String, selected_attestation: Dictionary) -> bool:
	var skipped = selected_market.is_empty() and selected_attestation.is_empty()
	if not skipped and (not Eligibility.markets().has(selected_market) or not Eligibility.attestation_valid(selected_attestation, {}, MAX_ATTESTATION_DAYS)):
		return false
	var config = ConfigFile.new()
	config.set_value(SECTION, "version", 1)
	config.set_value(SECTION, "skipped", skipped)
	if not skipped:
		config.set_value(SECTION, "market", selected_market)
		config.set_value(SECTION, "age_band", selected_attestation.age_band)
		config.set_value(SECTION, "attested_on", selected_attestation.attested_on)
	if config.save(SETTINGS_PATH) != OK:
		return false
	market = selected_market
	attestation = selected_attestation.duplicate()
	saved = true
	return true
