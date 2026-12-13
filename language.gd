extends RefCounted

var greek := false

func t(en: String, el: String) -> String:
	return el if greek else en

func num(amount: float, decimals := 0) -> String:
	var parts := ("%.*f" % [decimals,absf(amount)]).split(".")
	var digits := parts[0]
	var i := digits.length() - 3
	while i > 0:
		digits = digits.insert(i, t(",","."))
		i -= 3
	if decimals > 0:
		digits += t(".",",") + parts[1]
	return ("−" if amount < 0 else "") + digits

func euro(amount: float, decimals := 0) -> String:
	var value := num(amount,decimals)
	return t("€" + value, value + " €")

func date_text(d: Dictionary) -> String:
	var months := t("Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec","Ιαν Φεβ Μαρ Απρ Μαΐ Ιουν Ιουλ Αυγ Σεπ Οκτ Νοε Δεκ").split(" ")
	return "%d %s %d" % [d.day,months[d.month-1],d.year]
