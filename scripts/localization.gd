extends Node

signal language_changed
signal money_changed(balance: int)

var language: String = "pt_BR"
var money: int = 10000
var _config := ConfigFile.new()

func _ready() -> void:
	if _config.load("user://settings.cfg") == OK:
		language = str(_config.get_value("game", "language", "pt_BR"))
	money = int(_config.get_value("game", "money", 10000))

func set_language(value: String) -> void:
	var next_language := "en" if value == "en" else "pt_BR"
	if language == next_language:
		return
	language = next_language
	_config.set_value("game", "language", language)
	_config.save("user://settings.cfg")
	language_changed.emit()

func get_text(key: String) -> String:
	var pt := {
		"paused":"PAUSADO", "resume":"VOLTAR À PARTIDA", "settings":"CONFIGURAÇÕES", "quit":"SAIR DO JOGO",
		"mission_meet":"Ponto de encontro", "mission_village":"Desafio da vila", "mission_festival":"Retorno ao festival",
		"mission_marina":"Desafio da marina", "mission_coast":"Sprint da costa", "mission_highway":"Grande final na estrada",
		"missions_complete":"EVENTOS CONCLUÍDOS! VOLTE AO FESTIVAL.",
		"event":"EVENTO %d/%d  •  %s",
		"mission_intro":"HORIZON FESTIVAL  •  EVENTO %d\n%s\nSiga a rota azul! Recompensa: US$ %d.",
		"missions_complete_intro":"DESAFIO CONCLUÍDO!\nVocê terminou os eventos desta etapa."
	}
	var en := {
		"paused":"PAUSED", "resume":"RESUME GAME", "settings":"SETTINGS", "quit":"QUIT GAME",
		"mission_meet":"Meet-up point", "mission_village":"Village challenge", "mission_festival":"Return to the festival",
		"mission_marina":"Marina challenge", "mission_coast":"Coastal sprint", "mission_highway":"Highway grand finale",
		"missions_complete":"EVENTS COMPLETE! RETURN TO THE FESTIVAL.",
		"event":"EVENT %d/%d  •  %s",
		"mission_intro":"HORIZON FESTIVAL  •  EVENT %d\n%s\nFollow the blue route! Reward: US$ %d.",
		"missions_complete_intro":"CHALLENGE COMPLETE!\nYou finished this stage's events."
	}
	return str((en if language == "en" else pt).get(key, key))

func get_npc_line(index: int) -> String:
	var pt := ["Ei! Bem-vindo ao festival!", "A próxima corrida vai começar!", "Que carro incrível!", "Siga as placas azuis!"]
	var en := ["Hey! Welcome to the festival!", "The next race is about to start!", "What an awesome car!", "Follow the blue signs!"]
	var lines: Array = en if language == "en" else pt
	return lines[posmod(index, lines.size())]

func get_money_text() -> String:
	return "US$ %d" % money

func add_money(amount: int) -> void:
	if amount <= 0:
		return
	money += amount
	_config.set_value("game", "money", money)
	_config.save("user://settings.cfg")
	money_changed.emit(money)

func spend_money(amount: int) -> bool:
	if amount <= 0 or money < amount:
		return false
	money -= amount
	_config.set_value("game", "money", money)
	_config.save("user://settings.cfg")
	money_changed.emit(money)
	return true

func reset_progress_money() -> void:
	# Retorna ao saldo inicial sem apagar idioma ou outras preferências.
	money = 10000
	_config.set_value("game", "money", money)
	_config.save("user://settings.cfg")
	money_changed.emit(money)
