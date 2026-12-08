extends SceneTree
## Synthetic HTTP responses only. No Worker or Google Play requests.
const ORIGIN = "https://commerce.example.invalid"
const OTHER_ORIGIN = "https://other.example.invalid"
const CONFIG = {"worker_url": ORIGIN}
const PURCHASE = {"package_name": "com.sungati.sugarfall", "product_id": "sugarfall_bakery_ability", "purchase_token": "synthetic-purchase"}
const PROOF = {"package_name": "com.sungati.sugarfall", "product_id": "sugarfall_bakery_ability", "purchase_token": "synthetic-purchase",
		"verified": true, "acknowledged": true, "purchase_state": "purchased", "purchase_option_id": "early-unlock",
		"verified_at": 1700000000000, "revalidate_after_seconds": 300}
const AUTH_REPLY = {"ok": true, "data": {"session_token": "worker.v1.synthetic", "expires_in": 3600}}
const PROOF_REPLY = {"ok": true, "data": PROOF}
const UNAUTHORIZED = {"ok": false, "code": 401}
const Billing = preload("res://scripts/area_play_billing.gd")
var passed = 0
var failed: Array[String] = []

class Verifier extends "res://scripts/worker_purchase_verifier.gd":
	var calls: Array = []
	var sessions: Array = []
	var proofs: Array = []
	var session_reply: Dictionary = AUTH_REPLY
	var proof_reply: Dictionary = PROOF_REPLY
	var session_delay = 1
	var proof_delay = 1

	func _post(url: String, data: Dictionary, headers: PackedStringArray = PackedStringArray()) -> Dictionary:
		calls.append({"url": url, "data": data.duplicate(true), "headers": headers})
		var session_request = url.ends_with(SESSION_PATH)
		var queue = sessions if session_request else proofs
		var result = queue.pop_front() if not queue.is_empty() else (session_reply if session_request else proof_reply)
		for i in range(session_delay if session_request else proof_delay): await get_tree().process_frame
		return result.duplicate(true)

	func session_calls() -> Array:
		return calls.filter(func(call): return call.url.ends_with(SESSION_PATH))

	func proof_calls() -> Array:
		return calls.filter(func(call): return call.url.ends_with(VERIFY_PATH))

class Job extends RefCounted:
	var done = false
	var result: Dictionary = {}
	func start(client, purchase):
		result = await client.verify_purchase(purchase)
		done = true

class NativeInventory extends Node:
	signal query_purchases_response(response: Dictionary)
	signal on_purchase_updated(response: Dictionary)
	var queries = 0

	func is_ready() -> bool: return true
	func query_product_details(_products, _type): pass
	func query_purchases(_type): queries += 1

func billing_fixture(verifier: Verifier, native: NativeInventory) -> RefCounted:
	var billing = Billing.new()
	root.add_child(native)
	billing._client = native
	billing.configure_backend(verifier.verify_purchase)
	native.query_purchases_response.connect(billing._on_owned_purchases)
	native.on_purchase_updated.connect(billing._on_purchase_updated)
	billing._on_connected()
	return billing

func wait_for_inventory(billing):
	for frame in range(32):
		if billing.initial_restore_finished(): return
		await process_frame

func check_restart_restore(persist: bool):
	var native_purchase = {
		"package_name": PURCHASE.package_name, "product_ids": PackedStringArray([PURCHASE.product_id]),
		"purchase_token": PURCHASE.purchase_token, "purchase_state": Billing.PURCHASED, "is_acknowledged": false,
	}
	var client = fixture(persist)
	check(client.configure(CONFIG), "Configure the Worker verifier for the native billing fixture")
	var native = NativeInventory.new()
	var billing = billing_fixture(client, native)
	native.query_purchases_response.emit({"response_code": 0, "purchases": []})
	await wait_for_inventory(billing)
	native.on_purchase_updated.emit({"response_code": 0, "purchases": [native_purchase]})
	for frame in range(32):
		if billing.has_entitlement(PURCHASE.product_id): break
		await process_frame
	check(billing.has_entitlement(PURCHASE.product_id) and client.proof_calls().size() == 1,
			"A native payment update reaches the Worker and grants the acknowledged proof")
	native.free()
	client.free()

	var restarted = fixture(persist)
	check(restarted.configure(CONFIG), "A fresh process configures the same Worker origin")
	var fresh_native = NativeInventory.new()
	var fresh_billing = billing_fixture(restarted, fresh_native)
	check(not fresh_billing.has_entitlement(PURCHASE.product_id) and fresh_native.queries == 1 and restarted.calls.is_empty(),
			"Cold startup requests Play inventory before any Worker verification and has no local grant")
	fresh_billing.restore()
	check(fresh_native.queries == 1, "Manual restore joins the outstanding startup inventory query")
	native_purchase.is_acknowledged = true
	fresh_native.query_purchases_response.emit({"response_code": 0, "purchases": [native_purchase]})
	await wait_for_inventory(fresh_billing)
	check(fresh_billing.initial_restore_finished() and fresh_billing.restore_status().success and fresh_billing.has_entitlement(PURCHASE.product_id),
			"A cold Play inventory callback restores an acknowledged purchase through the Worker")
	check(restarted.proof_calls().size() == 1 and restarted.proof_calls().front().data == PURCHASE,
			"Cold restore sends the exact purchase once even though Play already acknowledged it")
	check(restarted.session_calls().size() == (0 if persist else 1),
			"Cold restore reuses a same-origin session when it exists and otherwise opens one")
	fresh_native.free()
	restarted.free()

func wait_jobs(jobs: Array):
	for i in range(32):
		if jobs.all(func(job): return job.done): return
		await process_frame
	check(false, "Concurrent requests finish within the fixture frame bound")

func check(value: bool, label: String):
	if value: passed += 1
	else: failed.append(label)
	print("PASS: " if value else "FAIL: ", label)

func fixture(persist: bool = false) -> Verifier:
	var client = Verifier.new()
	client.persist_auth = persist
	root.add_child(client)
	return client

func auth_reply(token: String) -> Dictionary:
	return {"ok": true, "data": {"session_token": token, "expires_in": 3600}}

func check_configuration(client: Verifier):
	check(not client.configure({}), "Missing Worker origin keeps verification unavailable")
	check(not client.configure({"billing": "invalid"}), "Malformed nested configuration fails closed")
	check(not client.configure({"verification_url": ORIGIN, "firebase_web_api_key": "obsolete", "firebase_project_id": "obsolete"}),
			"Legacy project credentials cannot enable verification")
	for url in ["http://example.invalid", "https://", "https://user@example.invalid", "https://example.invalid/#fragment",
			"https://example.invalid/?token=query", "https://bad host", "https://-bad.invalid", "https://example.invalid:8443",
			ORIGIN + "/v1/verify-purchase", ORIGIN + "\n", ORIGIN + "//"]:
		check(not client.configure({"worker_url": url}), "Malformed or non-origin Worker URL is rejected: " + url.strip_edges())
	check(client.configure({"billing": {"worker_url": "https://Commerce.EXAMPLE.invalid:443/"}}) and client._origin == ORIGIN,
			"Normalize a valid HTTPS origin with its default port and optional trailing slash")
	var request = client._new_http_request()
	check(request.max_redirects == 0 and request.timeout == 15.0 and request.body_size_limit == 65536,
			"Native HTTP requests disable redirects and bound time and response size")
	request.free()
	for change in [{}, {"package_name": "com.qriscuit.sugarfall"}, {"product_id": "coins"}, {"purchase_token": ""}, {"purchase_token": "invalid\n"}]:
		var value = {} if change.is_empty() else PURCHASE.duplicate()
		value.merge(change, true)
		check(not (await client.verify_purchase(value)).get("verified", false), "Malformed or foreign purchase cannot request a grant")
	check(client.calls.is_empty(), "Invalid purchases perform no session or verification traffic")

func check_proofs(client: Verifier):
	for property in ["verified", "acknowledged", "purchase_state", "package_name", "product_id", "purchase_token",
			"purchase_option_id", "verified_at", "revalidate_after_seconds"]:
		var malformed = PROOF.duplicate()
		malformed[property] = false if property in ["verified", "acknowledged"] else "wrong"
		client.proof_reply = {"ok": true, "data": malformed}
		check(not (await client.verify_purchase(PURCHASE)).get("verified", false), "Server response must prove exact " + property)
	for change in [{"verified": 1}, {"acknowledged": 1}, {"verified_at": INF}, {"revalidate_after_seconds": 301}, {"revalidate_after_seconds": true}]:
		var malformed = PROOF.duplicate()
		malformed.merge(change, true)
		client.proof_reply = {"ok": true, "data": malformed}
		check(not (await client.verify_purchase(PURCHASE)).get("verified", false), "Proof fields must have valid types and bounds")
	client.proof_reply = PROOF_REPLY
	check((await client.verify_purchase(PURCHASE)) == PROOF, "An exact verified and acknowledged permanent purchase passes through")
	var first_request = client.calls.front()
	var last_request = client.calls.back()
	check(client.session_calls().size() == 1 and first_request == {"url": ORIGIN + client.SESSION_PATH, "data": {}, "headers": PackedStringArray()},
			"Requests reuse one anonymous Worker session issued without sending purchase data")
	check(last_request == {"url": ORIGIN + client.VERIFY_PATH, "data": PURCHASE,
			"headers": PackedStringArray(["Authorization: Bearer worker.v1.synthetic"])},
			"Only the configured Worker receives the exact Play identifiers and session header")
	var ad_purchase = PURCHASE.duplicate()
	ad_purchase.merge({"product_id": "remove_ads", "purchase_token": "fixture-remove-ads"}, true)
	var ad_proof = PROOF.duplicate()
	ad_proof.merge(ad_purchase, true)
	client.proof_reply = {"ok": true, "data": ad_proof}
	check(not (await client.verify_purchase(ad_purchase)).get("verified", false), "An early-unlock proof cannot grant Remove Ads")
	ad_proof.purchase_option_id = "remove-ads"
	check((await client.verify_purchase(ad_purchase)) == ad_proof, "Remove Ads requires the exact permanent product proof")
	for pair in [["purchase_cancelled", "cancelled"], ["purchase_not_found", "revoked"],
			["purchase_refunded_or_invalid_quantity", "revoked"], ["purchase_consumed_or_unknown", "revoked"]]:
		client.proof_reply = {"ok": false, "code": 403, "data": {"verified": false, "acknowledged": false,
				"retryable": false, "error": pair[0], "purchase_state": pair[1]}}
		var denied = await client.verify_purchase(PURCHASE)
		check(denied.get("revoked", false) and not denied.verified and denied.package_name == PURCHASE.package_name and
				denied.product_id == PURCHASE.product_id and denied.purchase_token == PURCHASE.purchase_token and denied.purchase_state == pair[1],
				"Authoritative " + pair[0] + " revocation is bound to the outstanding purchase")
	for status in [403, 429, 503]:
		client.proof_reply = {"ok": false, "code": status}
		var before = client.calls.size()
		var failed_proof = await client.verify_purchase(PURCHASE)
		check(not failed_proof.verified and not failed_proof.get("revoked", false) and client.calls.size() == before + 1,
				"Generic denial, rate limit and outage neither revoke nor start new sessions")
	client.proof_reply = PROOF_REPLY

func check_recovery(client: Verifier):
	client.calls.clear()
	client._expires_at = 0
	client.session_reply = auth_reply("worker.expiry.replacement")
	check((await client.verify_purchase(PURCHASE)) == PROOF and client.session_calls().size() == 1,
			"Expired session is replaced without losing Play ownership")
	client.calls.clear()
	client.proofs = [UNAUTHORIZED]
	client.session_reply = auth_reply("worker.unauthorized.replacement")
	check((await client.verify_purchase(PURCHASE)) == PROOF and client.session_calls().size() == 1 and client.proof_calls().size() == 2,
			"One 401 creates one replacement session and retries one verification")
	check(client.proof_calls().back().headers == PackedStringArray(["Authorization: Bearer worker.unauthorized.replacement"]),
			"Unauthorized credential is replaced before retry")
	client.calls.clear()
	client.proof_reply = UNAUTHORIZED
	check(not (await client.verify_purchase(PURCHASE)).get("verified", false) and client.session_calls().size() == 1
			and client.proof_calls().size() == 2 and client._session_token.is_empty(),
			"Repeated 401 ends the bounded retry and clears the rejected session")
	for invalid in [{"session_token": "bad\r\nheader", "expires_in": 3600}, {"session_token": "bad\n", "expires_in": 3600},
			{"session_token": "", "expires_in": 3600}, {"session_token": "x".repeat(2049), "expires_in": 3600},
			{"session_token": "valid", "expires_in": "3600"}, {"session_token": "valid", "expires_in": 15},
			{"session_token": "valid", "expires_in": 86401}]:
		client.configure(CONFIG)
		client.calls.clear()
		client.session_reply = {"ok": true, "data": invalid}
		check(not (await client.verify_purchase(PURCHASE)).get("verified", false) and client._session_token.is_empty() and client.proof_calls().is_empty(),
				"An invalid session token or lifetime cannot be cached or sent")
	client.session_reply = AUTH_REPLY
	client.proof_reply = PROOF_REPLY

func check_concurrency(client: Verifier):
	client.configure(CONFIG)
	client.calls.clear()
	client.sessions = [auth_reply("worker.concurrent.first"), auth_reply("worker.concurrent.second")]
	client.proofs = [UNAUTHORIZED, UNAUTHORIZED]
	var first = Job.new()
	var second = Job.new()
	first.start(client, PURCHASE)
	second.start(client, PURCHASE)
	await wait_jobs([first, second])
	check(first.result == PROOF and second.result == PROOF, "Two concurrent 401 responses recover safely")
	check(client.session_calls().size() == 2 and client.proof_calls().size() == 4, "Concurrent requests share the initial session and the renewal")
	client.calls.clear()
	client.proofs = [UNAUTHORIZED]
	client.proof_delay = 4
	var late = Job.new()
	late.start(client, PURCHASE)
	client._session_token = "worker.newer.session"
	await wait_jobs([late])
	check(late.result == PROOF and client._session_token == "worker.newer.session" and client.session_calls().is_empty(),
			"A delayed 401 cannot erase or rotate a newer session")

	client.configure(CONFIG)
	client.calls.clear()
	client.session_delay = 4
	first = Job.new()
	second = Job.new()
	first.start(client, PURCHASE)
	second.start(client, PURCHASE)
	client.configure({"worker_url": OTHER_ORIGIN})
	client.session_delay = 1
	client.proof_delay = 1
	client.session_reply = auth_reply("worker.other.host")
	var replacement = Job.new()
	replacement.start(client, PURCHASE)
	await wait_jobs([first, second, replacement])
	check(not first.result.get("verified", false) and not second.result.get("verified", false),
			"Configuration change rejects the stale session leader and waiter")
	check(replacement.result == PROOF and client._session_token == "worker.other.host"
			and client.proof_calls().size() == 1 and client.proof_calls()[0].url == OTHER_ORIGIN + client.VERIFY_PATH,
			"Only the replacement Worker receives verification after configuration changes")
	client.proof_delay = 4
	late = Job.new()
	late.start(client, PURCHASE)
	client.configure(CONFIG)
	await wait_jobs([late])
	check(not late.result.get("verified", false), "In-flight proof from the previous Worker is discarded")

	client.calls.clear()
	client.session_reply = {"ok": false, "code": 503}
	first = Job.new()
	second = Job.new()
	first.start(client, PURCHASE)
	second.start(client, PURCHASE)
	await wait_jobs([first, second])
	check(not first.result.get("verified", false) and not second.result.get("verified", false) and not client._authenticating
			and client.calls.size() == 1, "Shared session failure releases current callers after one request")

func check_disk_cache():
	var client = fixture(true)
	client.configure(CONFIG)
	var saved = await client.verify_purchase(PURCHASE)
	check(saved == PROOF and FileAccess.file_exists(client.AUTH_PATH), "Worker writes only its own session cache")
	client.queue_free()
	var restarted = fixture(true)
	restarted.configure(CONFIG)
	check((await restarted.verify_purchase(PURCHASE)) == PROOF and restarted.session_calls().is_empty(),
			"Restart reuses a current session only for the same Worker origin")
	restarted.configure({"worker_url": OTHER_ORIGIN})
	restarted.calls.clear()
	restarted.session_reply = auth_reply("worker.fresh.host")
	check((await restarted.verify_purchase(PURCHASE)) == PROOF and restarted.session_calls().size() == 1
			and restarted.proof_calls().back().headers == PackedStringArray(["Authorization: Bearer worker.fresh.host"]),
			"Different Worker origin never receives the previous saved credential")
	restarted.proof_reply = UNAUTHORIZED
	restarted.session_reply = {"ok": false, "code": 503}
	await restarted.verify_purchase(PURCHASE)
	check(not FileAccess.file_exists(restarted.AUTH_PATH), "401 removes the rejected saved session even if replacement fails")
	restarted.queue_free()

func _initialize():
	print("WORKER_VERIFIER_QA_USER_DIR=", OS.get_user_data_dir())
	call_deferred("run")

func run():
	var client = fixture()
	await check_configuration(client)
	await check_proofs(client)
	await check_recovery(client)
	await check_concurrency(client)
	await check_restart_restore(false)
	if "--worker-auth-qa-isolated" in OS.get_cmdline_user_args():
		if OS.get_user_data_dir().to_lower().contains("sugarfall-worker-client-qa"):
			await check_disk_cache()
			await check_restart_restore(true)
		else:
			check(false, "Disk fixture requires an isolated Worker-client QA profile")
	client.queue_free()
	print("WORKER_VERIFIER_QA_RESULT passed=%d failed=%d" % [passed, failed.size()])
	quit(0 if failed.is_empty() else 1)
