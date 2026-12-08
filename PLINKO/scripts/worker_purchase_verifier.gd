extends Node
## The commerce Worker issues short-lived sessions. Google Play purchase tokens
## identify permanent ownership, so a fresh anonymous session can restore it.
const ProductCatalog = preload("res://scripts/play_product_catalog.gd")
const PACKAGE = "com.sungati.sugarfall"
const PRODUCTS = ProductCatalog.PRODUCTS
const SESSION_PATH = "/v1/session"
const VERIFY_PATH = "/v1/verify-purchase"
const SESSION_REFRESH_MARGIN = 15
const MAX_SESSION_TTL = 3600
const MAX_SESSION_LENGTH = 2048
const MAX_PROOF_TTL = 300.0
const AUTH_PATH = "user://worker_commerce_auth.json"
signal authentication_finished(success: bool)
var _origin = ""
var _session_token = ""
var _expires_at = 0
var _authenticating = false
var _loaded_auth = false
var _generation = 0
var persist_auth = true
var error = "Purchase verification is not configured."

func configure(config: Dictionary) -> bool:
	_generation += 1
	var was_authenticating = _authenticating
	_authenticating = false
	var billing = config.get("billing", config)
	_origin = _worker_origin(billing.get("worker_url")) if billing is Dictionary else ""
	_session_token = ""
	_expires_at = 0
	_loaded_auth = false
	error = "" if is_configured() else "Purchase verification is not configured."
	# Release existing waiters; old network replies may not overwrite this config.
	if was_authenticating: authentication_finished.emit(false)
	return is_configured()

func _matches(value: String, pattern: String) -> bool:
	var expression = RegEx.new()
	return expression.compile(pattern)==OK and expression.search(value)!=null

func _worker_origin(endpoint) -> String:
	if not endpoint is String or endpoint.length()>266 or not _matches(endpoint,"^https://[A-Za-z0-9.-]+(?::443)?/?\\z"):
		return ""
	var host = endpoint.substr(8).trim_suffix("/").trim_suffix(":443")
	if host.length()>253: return ""
	for label in host.split("."):
		if not _matches(label,"^[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?\\z"): return ""
	return "https://" + host.to_lower()

func is_configured() -> bool:
	return not _origin.is_empty()

func _new_http_request() -> HTTPRequest:
	var request = HTTPRequest.new()
	request.timeout = 15.0
	request.body_size_limit = 65536
	# Keep session credentials and purchase tokens on the configured origin.
	request.max_redirects = 0
	return request

func _post(url: String, data: Dictionary, headers: PackedStringArray = PackedStringArray()) -> Dictionary:
	if not is_configured() or url not in [_origin + SESSION_PATH, _origin + VERIFY_PATH] or not is_inside_tree():
		return {"ok":false,"error":"Verification service is unavailable."}
	var request = _new_http_request()
	add_child(request)
	var sent = request.request(url, headers + PackedStringArray(["Content-Type: application/json"]),
			HTTPClient.METHOD_POST, JSON.stringify(data))
	if sent != OK:
		request.queue_free()
		return {"ok":false,"error":"Could not connect. Try Restore purchases."}
	var reply = await request.request_completed
	request.queue_free()
	if reply.size()!=4 or reply[0]!=HTTPRequest.RESULT_SUCCESS: return {"ok":false,"error":"Connection failed. Try Restore purchases."}
	var parsed = JSON.parse_string(reply[3].get_string_from_utf8())
	if int(reply[1])<200 or int(reply[1])>=300:
		return {"ok":false,"code":int(reply[1]),"data":parsed if parsed is Dictionary else {},"error":"Verification could not finish. Try Restore purchases."}
	if not parsed is Dictionary: return {"ok":false,"error":"Verification returned an invalid response."}
	return {"ok":true,"data":parsed}

func _load_session():
	if _loaded_auth: return
	_loaded_auth = true
	if not persist_auth or not FileAccess.file_exists(AUTH_PATH): return
	var file = FileAccess.open(AUTH_PATH,FileAccess.READ)
	if file==null or file.get_length()>16384: return
	var saved = JSON.parse_string(file.get_as_text())
	if not saved is Dictionary or saved.get("version")!=1 or saved.get("origin")!=_origin:
		return
	var expiry = saved.get("expires_at")
	var now = int(Time.get_unix_time_from_system())
	if _valid_session_token(saved.get("session_token")) and _whole_number(expiry) and expiry > now + SESSION_REFRESH_MARGIN and expiry <= now + MAX_SESSION_TTL:
		_session_token = saved.session_token
		_expires_at = int(expiry)

func _save_session():
	if not persist_auth or _session_token.is_empty(): return
	# Keep session credentials separate from progress saves.
	var file = FileAccess.open(AUTH_PATH+".tmp",FileAccess.WRITE)
	if file==null: return
	file.store_string(JSON.stringify({"version":1,"origin":_origin,"session_token":_session_token,"expires_at":_expires_at}))
	file.flush()
	var saved = file.get_error()==OK
	file.close()
	if saved: DirAccess.rename_absolute(ProjectSettings.globalize_path(AUTH_PATH+".tmp"),ProjectSettings.globalize_path(AUTH_PATH))

func _clear_rejected_session(rejected_token: String):
	if _session_token != rejected_token: return
	_session_token = ""
	_expires_at = 0
	if persist_auth:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(AUTH_PATH))

func _valid_session_token(value) -> bool:
	return value is String and value.length()<=MAX_SESSION_LENGTH and _matches(value,"^[A-Za-z0-9._~-]+\\z")

func _whole_number(value) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and floorf(float(value))==float(value)

func _session_is_current() -> bool:
	return not _session_token.is_empty() and Time.get_unix_time_from_system() < _expires_at - SESSION_REFRESH_MARGIN

func _accept_session(data: Dictionary) -> bool:
	var token = data.get("session_token")
	var ttl = data.get("expires_in")
	if not _valid_session_token(token) or not _whole_number(ttl) or ttl <= SESSION_REFRESH_MARGIN or ttl > 86400:
		return false
	_session_token = token
	_expires_at = int(Time.get_unix_time_from_system()) + mini(int(ttl), MAX_SESSION_TTL)
	return true

func _finish_auth(generation: int, success: bool) -> bool:
	if generation!=_generation: return false
	if success: _save_session()
	else: error = "Could not connect to purchase verification. Try Restore purchases."
	_authenticating = false
	authentication_finished.emit(success)
	return success and generation==_generation

func _authenticate() -> bool:
	if not is_configured(): return false
	var generation = _generation
	_load_session()
	if _session_is_current(): return true
	if _authenticating:
		var shared_success = await authentication_finished
		return generation==_generation and shared_success==true and _session_is_current()
	_authenticating = true
	_session_token = ""
	_expires_at = 0
	var response = await _post(_origin + SESSION_PATH, {})
	if generation!=_generation: return false
	return _finish_auth(generation,response.get("ok",false) and response.get("data") is Dictionary and _accept_session(response.data))

func _authoritative_revocation(response: Dictionary) -> String:
	if response.get("code",0)!=403: return ""
	var value = response.get("data",{})
	if not value is Dictionary or not value.get("verified") is bool or value.verified or not value.get("acknowledged") is bool or value.acknowledged or not value.get("retryable") is bool or value.retryable: return ""
	var code = value.get("error","")
	var state = value.get("purchase_state","")
	if code=="purchase_cancelled" and state=="cancelled": return state
	if code in ["purchase_not_found","purchase_refunded_or_invalid_quantity","purchase_consumed_or_unknown"] and state=="revoked": return state
	return ""

func _valid_proof(result: Dictionary, product: String, token: String) -> bool:
	if not result.get("verified") is bool or not result.verified or not result.get("acknowledged") is bool or not result.acknowledged or result.get("purchase_state","")!="purchased" or result.get("package_name","")!=PACKAGE or result.get("product_id","")!=product or result.get("purchase_token","")!=token or result.get("purchase_option_id","")!=ProductCatalog.purchase_option(product): return false
	var ttl = result.get("revalidate_after_seconds",0)
	var verified_at = result.get("verified_at",0)
	return (ttl is int or ttl is float) and is_finite(float(ttl)) and float(ttl)>0 and float(ttl)<=MAX_PROOF_TTL and (verified_at is int or verified_at is float) and is_finite(float(verified_at)) and float(verified_at)>0 and float(verified_at)<=9007199254740991.0 and floorf(float(verified_at))==float(verified_at)

func verify_purchase(purchase: Dictionary) -> Dictionary:
	var generation = _generation
	var product = purchase.get("product_id","")
	var token = purchase.get("purchase_token","")
	if not is_configured() or purchase.get("package_name","")!=PACKAGE or not product is String or product not in PRODUCTS or not token is String or token.is_empty() or token.length()>4096 or not _matches(token,"^[\\x21-\\x7e]+\\z"):
		return {"verified":false,"error":"Purchase verification is unavailable."}
	var body = {"package_name":PACKAGE,"product_id":product,"purchase_token":token}
	var response: Dictionary
	# Retry one unauthorized verification with a valid session, sharing any
	# in-progress renewal with the other purchases being verified.
	for attempt in range(2):
		var authenticated = await _authenticate()
		if generation!=_generation: return {"verified":false,"error":"Purchase configuration changed. Try Restore purchases."}
		if not authenticated: return {"verified":false,"error":error if not error.is_empty() else "Purchase verification is unavailable."}
		var sent_token = _session_token
		response = await _post(_origin + VERIFY_PATH, body, PackedStringArray(["Authorization: Bearer " + sent_token]))
		if generation!=_generation: return {"verified":false,"error":"Purchase configuration changed. Try Restore purchases."}
		if response.get("code",0)!=401: break
		_clear_rejected_session(sent_token)
	if not response.get("ok",false):
		error = response.get("error","Verification could not finish. Try Restore purchases.")
		var revoked = _authoritative_revocation(response)
		if not revoked.is_empty():
			return {"verified":false,"acknowledged":false,"revoked":true,"package_name":PACKAGE,"product_id":product,"purchase_token":token,"purchase_state":revoked,"error":error}
		return {"verified":false,"error":error}
	var result = response.get("data",{})
	if not result is Dictionary or not _valid_proof(result,product,token):
		error="Purchase could not be verified. Try Restore purchases."
		return {"verified":false,"error":error}
	error=""
	return result
