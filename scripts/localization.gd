extends Node

signal language_changed

var language: String = "pt_BR"
var _config := ConfigFile.new()

func _ready() -> void:
	if _config.load("user://settings.cfg") == OK:
		language = str(_config.get_value("game", "language", "pt_BR"))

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
		"missions_complete":"EVENTOS CONCLUÍDOS! VOLTE AO FESTIVAL.",
		"event":"EVENTO %d/%d  •  %s",
		"mission_intro":"HORIZON FESTIVAL  •  EVENTO %d\\n%s\\nSiga a rota azul e chegue ao ponto indicado!",
		"missions_complete_intro":"DESAFIO CONCLUÍDO!\\nVocê terminou os eventos desta etapa."
	}
	var en := {
		"paused":"PAUSED", "resume":"RESUME GAME", "settings":"SETTINGS", "quit":"QUIT GAME",
		"mission_meet":"Meet-up point", "mission_village":"Village challenge", "mission_festival":"Return to the festival",
		"missions_complete":"EVENTS COMPLETE! RETURN TO THE FESTIVAL.",
		"event":"EVENT %d/%d  •  %s",
		"mission_intro":"HORIZON FESTIVAL  •  EVENT %d\\n%s\\nFollow the blue route to the marked point!",
		"missions_complete_intro":"CHALLENGE COMPLETE!\\nYou finished this stage's events."
	}
	return str((en if language == "en" else pt).get(key, key))

func get_npc_line(index: int) -> String:
	var pt := ["Ei! Bem-vindo ao festival!", "A próxima corrida vai começar!", "Que carro incrível!", "Siga as placas azuis!"]
	var en := ["Hey! Welcome to the festival!", "The next race is about to start!", "What an awesome car!", "Follow the blue signs!"]
	var lines: Array = en if language == "en" else pt
	return lines[posmod(index, lines.size())]
