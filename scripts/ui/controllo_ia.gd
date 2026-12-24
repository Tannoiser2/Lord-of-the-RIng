class_name ControlloIA
extends RefCounted
## Le decisioni della parte guidata dal computer: avvisa la vista e lascia decidere l'IA.

var vista
var ia := IA.new()


func decide(m: Motore, lato: String, req: Dictionary) -> int:
	if vista != null:
		await vista.pensa(lato, req)
	return ia.scegli(m, lato, req)
