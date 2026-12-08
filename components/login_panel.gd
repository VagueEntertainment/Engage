extends PanelContainer

## Logging in (or signing up) with a Thicket account, to play online and keep high scores. Without
## one the game is played as a guest.

signal changed(account:String)  # the account's id, "" for a guest

var pending := false

func _ready() -> void:
	if Engine.is_editor_hint():
		return
	Service.auth.connect(_on_auth)
	show_who()

func account() -> String:
	return str(Service.network_data.get("id", ""))

func show_who() -> void:
	var name = str(Service.network_data.get("username", ""))
	var logged_in = account() != ""
	%Who.text = ("Logged in as %s" % name) if logged_in else "Playing as a guest"
	%Form.visible = !logged_in
	%LogOut.visible = logged_in

func _on_log_in_pressed() -> void:
	if %Username.text.strip_edges() == "" or %Password.text == "":
		%Note.text = "Your username and password."
		return
	pending = true
	%Note.text = "Logging in…"
	Service.account_login(%Username.text.strip_edges(), %Password.text, true)

func _on_sign_up_pressed() -> void:
	if %Username.text.strip_edges() == "" or %Password.text.length() < 8:
		%Note.text = "A username, and a password of 8 or more characters."
		return
	pending = true
	%Note.text = "Making your account…"
	Service.account_create(%Username.text.strip_edges(), %Password.text, "guest")

func _on_log_out_pressed() -> void:
	Service.account_logout()

func _on_auth(type, data) -> void:
	match type:
		"login":
			pending = false
			%Password.text = ""
			%Note.text = ""
			show_who()
			changed.emit(account())
		"created":
			%Note.text = "Account made. Keep this recovery code safe: %s" % str(data.get("recovery_code", ""))
			Service.account_login(%Username.text.strip_edges(), %Password.text, true)
		"auth_error":
			if pending:
				pending = false
				%Note.text = str(data)
		"logout":
			show_who()
			changed.emit("")
