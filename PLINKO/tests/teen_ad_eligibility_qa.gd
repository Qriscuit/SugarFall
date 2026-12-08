extends SceneTree
const Eligibility = preload("res://scripts/teen_ad_eligibility.gd")
const TODAY = {"year": 2026, "month": 12, "day": 7}

var passed: int = 0
var failures: Array[String] = []

func check(condition: bool, label: String) -> void:
	if condition:
		passed += 1
	else:
		failures.append(label)
		print("FAIL: ", label)

func attested_band(band: String) -> Dictionary:
	return {"age_band": band, "attested_on": "2026-12-07"}

func blocked(decision: Dictionary) -> bool:
	return decision.treatment == "blocked" and not decision.rewarded and not decision.interstitial

func check_attestation() -> void:
	var adult = Eligibility.attest_birth_month(2008, 11, TODAY)
	check(adult == attested_band("18_plus"), "Attestation stores only an age band and the local date of entry")
	check(Eligibility.attest_birth_month(2008, 12, TODAY) == attested_band("17"), "An unknown birthday later this month does not qualify as adult")
	check(Eligibility.attest_birth_month(2013, 12, TODAY) == attested_band("under_13"), "An unknown birthday later this month does not qualify as thirteen")
	var last_day = {"year": 2026, "month": 12, "day": 31}
	check(Eligibility.attest_birth_month(2008, 12, last_day).age_band == "18_plus", "The last possible birthday establishes adult status")
	check(Eligibility.attest_birth_month(2013, 12, last_day).age_band == "13", "The last possible birthday establishes thirteen")
	var leap_month = {"year": 2018, "month": 2, "day": 28}
	check(Eligibility.attest_birth_month(2000, 2, leap_month).age_band == "17", "A possible leap-day birthday stays below adult through February 28")
	check(Eligibility.attest_birth_month(2000, 2, {"year": 2018, "month": 3, "day": 1}).age_band == "18_plus", "March establishes age for an unknown February birthday")
	check(Eligibility.attest_birth_month(2001, 2, {"year": 2020, "month": 2, "day": 28}).age_band == "18_plus", "A non-leap birth month ends on February 28 even in a later leap year")
	check(Eligibility.attest_birth_month(2027, 1, TODAY).is_empty(), "Future birth year is rejected")
	check(Eligibility.attest_birth_month(2026, 12, {"year": 2026, "month": 11, "day": 1}).is_empty(), "Future birth month is rejected")
	check(Eligibility.attest_birth_month(2000, 0, TODAY).is_empty(), "Month zero is rejected")
	check(Eligibility.attest_birth_month(2000, 13, TODAY).is_empty(), "Month thirteen is rejected")
	check(Eligibility.attest_birth_month(0, 1, TODAY).is_empty(), "Year zero is rejected")
	check(Eligibility.attest_birth_month(2000, 1, {"year": 2026, "month": 2, "day": 29}).is_empty(), "Impossible local date is rejected")
	check(Eligibility.attestation_valid(adult, TODAY), "A valid local attestation can be read")
	check(not Eligibility.attestation_valid({"age_band": "18_plus", "attested_on": "2026-12-08"}, TODAY), "Future attestation does not authorize ads")
	check(not Eligibility.attestation_valid({"age_band": "18_plus", "attested_on": "2026-02-29"}, TODAY), "Impossible saved date does not authorize ads")
	check(not Eligibility.attestation_valid({"age_band": "18_plus", "attested_on": "2026-12-7"}, TODAY), "Noncanonical dates are rejected")
	check(not Eligibility.attestation_valid({"age_band": "18_plus", "attested_on": "2026-12-07", "birth_year": 2008}, TODAY), "Unexpected saved age input is rejected")
	check(not Eligibility.attestation_valid(attested_band("adult"), TODAY), "Unknown band is rejected")
	var later = {"year": 2026, "month": 12, "day": 10}
	check(Eligibility.attestation_valid(adult, later, 3), "An explicit freshness limit includes its final day")
	check(not Eligibility.attestation_valid(adult, later, 2), "An explicit freshness limit rejects stale attestations")
	check(Eligibility.attestation_valid(adult, later), "The default has no time-based expiry")

func check_default_policy() -> void:
	var markets = Eligibility.markets()
	check(markets.keys() == ["BR", "DE", "IN", "ID", "JP", "NL", "KR", "SE", "US"], "Market choices are the nine launch countries")
	check(markets.KR == "South Korea", "Market choices include usable display labels")
	markets.erase("BR")
	check(Eligibility.markets().has("BR"), "Changing a returned copy cannot change supported markets")
	var rules = Eligibility.read_config()
	check(rules.teen_rewarded_allowlist.is_empty(), "The shipped teen rewarded list has no approved markets")
	for market in Eligibility.markets():
		check(blocked(Eligibility.evaluate({}, market, true, null, TODAY)), "Missing attestation keeps ads off in " + market)
		check(blocked(Eligibility.evaluate(attested_band("under_13"), market, true, null, TODAY)), "Under-thirteen keeps ads off in " + market)
		check(blocked(Eligibility.evaluate(attested_band("17"), market, true, null, TODAY)), "The default denies teen ad startup in " + market)
		var before = Eligibility.evaluate(attested_band("18_plus"), market, false, null, TODAY)
		check(before.treatment == "adult" and not before.rewarded and not before.interstitial, "An adult has a local treatment before UMP in " + market)
		var after = Eligibility.evaluate(attested_band("18_plus"), market, true, null, TODAY)
		check(after.treatment == "adult" and after.rewarded and after.interstitial, "A consent-ready adult can request ads in " + market)
	check(blocked(Eligibility.evaluate(attested_band("18_plus"), "", true, null, TODAY)), "Unknown market disables ads even for an adult")
	check(blocked(Eligibility.evaluate(attested_band("18_plus"), "US,DE", true, null, TODAY)), "Conflicting market inputs fail closed")
	check(blocked(Eligibility.evaluate(attested_band("18_plus"), "US", true, {}, TODAY)), "An explicitly empty configuration fails closed")
	check(blocked(Eligibility.evaluate(attested_band("18_plus"), "US", true, [], TODAY)), "A malformed configuration fails closed")
	check(Eligibility.evaluate(attested_band("18_plus"), " se ", true, null, TODAY).rewarded, "Market input normalizes surrounding whitespace and case")

func check_approved_fixture() -> void:
	var fixture = Eligibility.read_config()
	fixture.teen_rewarded_allowlist = Eligibility.markets().keys() + ["FR"]
	fixture.market_rules.FR = 13
	var thresholds = {"DE": 16, "JP": 16, "NL": 16, "KR": 14, "SE": 13, "US": 13}
	for market in thresholds:
		var minimum: int = thresholds[market]
		check(fixture.market_rules[market] == minimum, "Expected planning threshold for " + market)
		check(blocked(Eligibility.evaluate(attested_band("under_13"), market, true, fixture, TODAY)), "The allowlist never permits under-thirteen in " + market)
		for age in range(13, 18):
			var record = attested_band(str(age))
			var result = Eligibility.evaluate(record, market, true, fixture, TODAY)
			check(result.rewarded == (age >= minimum) and not result.interstitial, "%s age %d is eligible only for reviewed optional rewards" % [market, age])
		var ready = Eligibility.evaluate(attested_band(str(minimum)), market, false, fixture, TODAY)
		check(ready.treatment == "teen_restricted" and not ready.rewarded and not ready.interstitial, "A reviewed teen can initialize consent before ad requests in " + market)
	for market in ["BR", "IN", "ID", "FR"]:
		check(blocked(Eligibility.evaluate(attested_band("17"), market, true, fixture, TODAY)), "An allowlist cannot enable unknown or unreviewed " + market)
	check(blocked(Eligibility.evaluate(attested_band("18_plus"), "FR", true, fixture, TODAY)), "A fixture cannot add an unrecognized adult market")
	fixture.market_rules.US = 13.5
	check(blocked(Eligibility.evaluate(attested_band("18_plus"), "US", true, fixture, TODAY)), "Fractional market rules fail closed")
	fixture.market_rules.US = 13
	fixture.teen_rewarded_allowlist = "US"
	check(blocked(Eligibility.evaluate(attested_band("17"), "US", true, fixture, TODAY)), "Malformed allowlists cannot enable a teen market")
	var older = {"year": 2028, "month": 12, "day": 7}
	var fresh_fixture = Eligibility.read_config()
	fresh_fixture.teen_rewarded_allowlist = ["US"]
	var original = Eligibility.evaluate(attested_band("17"), "US", true, fresh_fixture, older)
	check(original.treatment == "teen_restricted" and not original.interstitial, "Elapsed time never promotes a persisted teen age band")

func _initialize() -> void:
	check_attestation()
	check_default_policy()
	check_approved_fixture()
	print("TEEN_AD_ELIGIBILITY_QA_RESULT passed=%d failed=%d" % [passed, failures.size()])
	quit(0 if failures.is_empty() else 1)
