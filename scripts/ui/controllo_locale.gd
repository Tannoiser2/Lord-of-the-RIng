class_name ControlloLocale
extends RefCounted
## Le decisioni di una persona davanti a questo dispositivo.

var vista


func decide(m: Motore, lato: String, req: Dictionary) -> int:
	return await vista.chiedi_persona(m, lato, req)
