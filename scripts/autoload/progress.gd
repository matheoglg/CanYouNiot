extends Node
## Lo que se conserva entre niveles (autoload "Progress"): dinero, objetos
## comprados, casos cobrados y el estado de Mía. Se guarda con la partida.

signal changed

var money := 0
var owned: Array[String] = []
var status := "ENDEUDADA"
var last_case := 1
var last_payment := 0
var _paid: Array[int] = []


func reset() -> void:
	from_dict({})


## Cobra un caso resuelto (una sola vez) y actualiza el estado de Mía.
func complete_case(info: Dictionary) -> void:
	last_case = int(info.get("numero", 1))
	last_payment = int(info.get("pago", 0))
	status = info.get("estado_despues", status)
	if not _paid.has(last_case):
		_paid.append(last_case)
		money += last_payment
	changed.emit()


func can_buy(id: String, price: int) -> bool:
	return not owned.has(id) and money >= price


func buy(id: String, price: int) -> bool:
	if not can_buy(id, price):
		return false
	money -= price
	owned.append(id)
	changed.emit()
	return true


func to_dict() -> Dictionary:
	return {"money": money, "owned": owned, "status": status, "paid": _paid,
			"last_case": last_case, "last_payment": last_payment}


func from_dict(d: Dictionary) -> void:
	money = int(d.get("money", 0))
	owned.assign(d.get("owned", []))
	status = d.get("status", "ENDEUDADA")
	last_case = int(d.get("last_case", 1))
	last_payment = int(d.get("last_payment", 0))
	_paid.clear()
	for n in d.get("paid", []):
		_paid.append(int(n))
	changed.emit()
