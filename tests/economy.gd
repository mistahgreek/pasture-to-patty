extends SceneTree

const Sim = preload("res://sim.gd")
const Clock = preload("res://clock.gd")
const Save = preload("res://save.gd")
const Language = preload("res://language.gd")

var checks := 0
var failures := 0

func _initialize():
	test_language()
	test_clock()
	test_layout()
	test_service()
	test_farm()
	test_crops()
	test_save()
	test_year(false)
	test_year(true)
	test_failure(false)
	test_failure(true)
	print("Economy: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func check(ok: bool, label: String):
	checks += 1
	if not ok:
		failures += 1
		if failures <= 20:
			printerr("FAIL: ", label)

func near(actual: float, expected: float, label: String):
	check(absf(actual - expected) < 0.000001,
		"%s: got %.10f, expected %.10f" % [label, actual, expected])

func fresh() -> Sim:
	var sim := Sim.new()
	sim.start(718)
	return sim

func next_day(sim: Sim) -> bool:
	var event := false
	for i in range(144 - int(sim.s.block)):
		event = sim.tick()
		if sim.s.lost:
			break
	return event

func test_language():
	var lang := Language.new()
	var date := fresh().calendar(30)
	check(lang.date_text(date) == "1 May 2026", "English month")
	check(lang.euro(-1234567.25, 2) == "€−1,234,567.25", "English currency")
	check(lang.num(999.75) == "1,000", "round before grouping")
	lang.greek = true
	check(lang.t("Farm", "Φάρμα") == "Φάρμα", "Greek selection")
	check(lang.date_text(date) == "1 Μαΐ 2026", "Greek month")
	check(lang.euro(-1234567.25, 2) == "−1.234.567,25 €", "Greek currency")
	check(lang.num(0.5, 2) == "0,50", "Greek decimal padding")

func test_clock():
	var sim := fresh()
	var clock := Clock.new()
	for i in 3:
		check(clock.advance(0.25, sim) == 0, "fractional ticks accumulate")
	check(clock.advance(0.25, sim) == 1 and sim.s.block == 64, "normal speed")
	clock.change(2)
	check(clock.advance(5.0, sim) == 1, "frame delta capped at 250ms")
	near(clock.carry, 0.25, "carry after slow frame")
	clock.change(0)
	check(clock.advance(1.0, sim) == 0 and clock.carry == 0, "pause clears carry")
	clock.change(3)
	check(clock.advance(0.25, sim) == 7 and clock.advance(0.25, sim) == 8, "30x speed")
	clock.change(4)
	check(clock.advance(0.25, sim) == 60, "240x before event")
	sim.s.kg = 499.9
	var remaining: int = 144 - sim.s.block
	check(clock.advance(0.25, sim) == remaining and sim.s.block == 0, "stop at readiness milestone")
	check(clock.speed == 0 and not clock.until_event and clock.carry == 0, "event pause")
	sim.s.cash = Sim.CREDIT_LIMIT - 1
	clock.change(3)
	check(clock.advance(0.25, sim) == 1 and sim.s.lost and clock.speed == 0, "loss pauses clock")
	check(clock.advance(0.25, sim) == 0, "no ticks after loss")

func test_layout():
	var sim := fresh()
	var b := sim.active()
	var cash: float = sim.s.cash
	var till := Vector2i(4, 3)
	check(sim.capacity(b) == 7, "opening service capacity")
	check(not sim.build(till, "prep", 0), "occupied tile")
	check(not sim.build(Vector2i(10, 0), "table", 0), "outside floor")
	check(not sim.build(Vector2i.ZERO, "unknown", 0), "unknown equipment")
	near(sim.s.cash, cash, "rejected builds cost nothing")
	check(sim.build(till, "sell", 0) and sim.capacity(b) == 0, "missing till stops service")
	near(sim.s.cash, cash + 980 * 0.65, "resale value")
	check(sim.build(Vector2i(9, 7), "till", 2) and sim.capacity(b) == 5, "long walk")
	check(sim.build(Vector2i(5, 2), "till", 1) and sim.capacity(b) == 7, "shortest route")
	check(sim.action("hire") and sim.capacity(b) == 8, "grill bottleneck")
	check(sim.build(Vector2i(5, 0), "grill", 0) and sim.capacity(b) == 10, "prep bottleneck")
	near(sim.s.books.capital, cash - sim.s.cash, "net equipment capital")
	sim.s.cash = 229
	check(not sim.build(Vector2i.ZERO, "table", 0), "cannot build on credit")

func test_service():
	var sim := fresh()
	var s := sim.s
	var b := sim.active()
	b.queue = 10
	for i in 3:
		sim.tick()
	check(s.hour == 11 and b.today == 0, "closed before 11:00")
	sim.tick()
	check(b.today == 7 and s.books.served == 7, "first service block")
	near(s.books.sales, 7 * 6.9 / 1.13, "net sales")
	near(s.books.sales + s.books.vat, 7 * 6.9, "VAT reserve")
	near(s.cash, s.books.opening + s.books.sales - 7 * 1.14, "stock not paid twice")
	s.block = 137
	s.hour = 137 / 6.0
	b.queue = 20
	sim.tick()
	check(b.queue == 0 and b.missed >= 13, "clear waiting customers at close")
	var served: int = b.today
	sim.tick()
	check(b.today == served, "no service at 23:00")

func test_farm():
	var sim := fresh()
	var s := sim.s
	check(sim.action("automatic") and not sim.action("process"), "underweight cattle rejected")
	s.stock.maize = 10.0
	var feed: float = 6 * 3.2
	next_day(sim)
	near(s.stock.maize, 0, "consume feed even with automatic restaurant buying off")
	near(s.books.purchases, (feed - 9.99) * 0.28, "buy only shortfall after spoilage")
	near(s.books.farm, 48 + feed * 0.28 + 6 * 1.73, "care and feed expensed once")
	near(s.kg, 428 + 1.02 * 0.941, "normal ration weight gain")
	s.kg = 499.9
	var notices: Array[String] = []
	sim.notice.connect(func(code): notices.append(code))
	check(next_day(sim) and notices.has("ready"), "readiness on crossing 500 kg")
	var kg: float = s.kg * sim.c.live_to_saleable_beef
	check(sim.action("process") and s.herd == 5, "processing removes one animal")
	check(s.deliveries.size() == 1 and s.deliveries[0].day == s.day + 3, "three-day lead")
	for i in 2:
		next_day(sim)
		check(not notices.has("truck") and s.deliveries.size() == 1, "no early truck")
	for i in range(143 - int(s.block)):
		sim.tick()
	var before: float = s.stock.beef * 0.991
	var value: float = before * s.cost.beef
	check(sim.tick() and notices.count("truck") == 1 and s.deliveries.is_empty(), "truck at midnight")
	near(s.stock.beef, before + kg, "delivery after waste")
	near(s.stock.beef * s.cost.beef, value, "farm output has zero additional book cost")
	next_day(sim)
	check(notices.count("truck") == 1, "truck delivered only once")

func test_crops():
	var sim := fresh()
	var s := sim.s
	var notices: Array[String] = []
	sim.notice.connect(func(code): notices.append(code))
	check(sim.action("potato", 0) and sim.action("maize", 1), "plant both crops")
	check(not sim.action("maize", 0), "cannot plant twice")
	near(s.books.farm, 670, "seed costs")
	for i in 2:
		check(sim.action("water", i), "irrigate plot")
	for day in range(1, 114):
		notices.clear()
		next_day(sim)
		if day == 91 or day == 111:
			check(not sim.action("harvest", 0 if day == 91 else 1), "no early harvest")
		if day == 92:
			var potatoes: float = s.stock.potato
			check(notices.has("harvest") and sim.action("harvest", 0), "potato ready on day 92")
			near(s.stock.potato - potatoes, 3000, "irrigated potato yield")
			check(not sim.action("harvest", 0), "no duplicate harvest")
		if day == 112:
			check(notices.has("harvest") and s.fields[1].growth == 1.0,
				"maize ready on day 112 (growth %.16f)" % s.fields[1].growth)
		if day >= 112 and s.fields[1].growth >= 1:
			var maize: float = s.stock.maize
			check(sim.action("harvest", 1), "harvest mature maize")
			near(s.stock.maize - maize, 1098, "irrigated maize yield")
			print("Maize ready on day ", day)
			break

func test_save():
	var save := Save.new()
	save.folder = "user://economy-test-%d/" % OS.get_process_id()
	var dir := DirAccess.open("user://")
	var created := dir.make_dir(save.folder) == OK
	check(created, "create private test save folder")
	if not created:
		return
	var sim := fresh()
	check(save.load_latest().is_empty(), "fresh folder has no save")
	var previous := {}
	for day in 4:
		if day > 0:
			next_day(sim)
		if day == 2:
			previous = sim.s.duplicate(true)
		check(save.write(sim.s), "write autosave %d" % day)
		var slot := save.folder + "auto%d" % (day % 3)
		check(save.read_slot(slot).get("day") == day, "autosave rotation %d" % day)
	# If the writes straddled a whole-second boundary, recreate the timestamp tie.
	var newest := save.folder + "auto0"
	var older := save.folder + "auto2"
	for attempt in 3:
		if FileAccess.get_modified_time(newest) == FileAccess.get_modified_time(older):
			break
		if not save.write(previous) or not save.write(sim.s):
			break
	check(FileAccess.get_modified_time(newest) == FileAccess.get_modified_time(older),
		"same-second rotation fixture")
	var loaded_day: int = save.load_latest().get("day", -1)
	check(loaded_day == 3, "same-second autosave wrap: expected day 3, got %d" % loaded_day)
	var file := FileAccess.open(newest, FileAccess.READ_WRITE)
	if file:
		check(file.resize(file.get_length() - 1) == OK, "truncate actual payload")
		file.close()
	check(save.read_slot(newest).is_empty(), "reject truncated newest slot")
	check(save.load_latest().get("day") == 2, "fall back to previous autosave")
	check(save.load_latest(true).is_empty(), "manual load excludes autosaves")
	check(save.write(sim.s, true), "first manual save")
	next_day(sim)
	check(save.write(sim.s, true), "overwrite manual save")
	var state := save.load_latest(true)
	check(state.get("day") == 4, "manual overwrite restored")
	if not state.is_empty():
		var restored := Sim.new()
		restored.restore(state)
		for day in 30:
			next_day(sim)
			next_day(restored)
		check(var_to_bytes(sim.s) == var_to_bytes(restored.s), "exact replay across month end including RNG")
	for slot in Save.SLOTS:
		for suffix in ["", ".tmp"]:
			var path: String = save.folder + slot + suffix
			if FileAccess.file_exists(path):
				check(dir.remove(path) == OK, "remove test slot")
	check(dir.remove(save.folder) == OK, "remove private save folder")

func inventory(s: Dictionary) -> float:
	return s.stock.beef * s.cost.beef + s.stock.potato * s.cost.potato + s.stock.maize * s.cost.maize

func test_year(chain: bool):
	var sim := fresh()
	var s := sim.s
	var strategy := "chain" if chain else "default"
	var opening_stock := inventory(s)
	var opening_cash: float = s.cash
	if chain:
		for i in 8:
			check(sim.action("loan"), "borrow expansion funds")
		check(not sim.action("loan"), "loan limit")
		check(sim.action("expand") and sim.action("expand") and not sim.action("expand"), "three-shop limit")
		check(sim.action("contract") and sim.action("ads"), "launch promotion and supply contract")
	var total_profit := 0.0
	var total_served := 0
	var total_missed := 0
	var months := 0
	var win_day := -1
	for day in range(1, 397):
		var prefix := "%s day %d " % [strategy, day]
		var stock: Dictionary = s.stock.duplicate()
		var prior_sales: int = s.books.served
		var prior_buys: float = s.books.purchases
		var prices := [sim.quote("beef"), sim.quote("potato"), sim.quote("maize")]
		next_day(sim)
		check(not s.lost and s.day == day, prefix + "survival")
		if s.lost:
			break
		var closed: bool = s.date.day == 1
		var book: Dictionary = s.history[0] if closed else s.books
		var meals: int = book.served - prior_sales
		# Independent mass balance: portions, spoilage, feed, then restocking.
		var buys := 0.0
		for i in 2:
			var item: String = ["beef", "potato"][i]
			var target: float = [72.0, 112.0][i] * s.shops.size()
			var left: float = (stock[item] - meals * [0.135, 0.21][i]) * [0.991, 0.994][i]
			check(left >= -0.000001, prefix + "sufficient " + item)
			if left < 0.62 * target:
				buys += (target - left) * prices[i]
				left = target
			near(s.stock[item], left, prefix + item)
		var maize: float = stock.maize * 0.999 - 6 * 3.2
		buys += maxf(0, -maize) * prices[2]
		near(s.stock.maize, maxf(0, maize), prefix + "maize")
		near(book.purchases - prior_buys, buys, prefix + "purchases")
		# Consumption is already in profit; only the change in stock value bridges to cash.
		near(book.opening, opening_cash, prefix + "opening cash")
		near(s.cash, opening_cash + sim.profit(book) + opening_stock - inventory(s)
			- book.capital - book.finance, prefix + "cash reconciliation")
		if closed:
			months += 1
			near(book.closing, s.cash, prefix + "closing cash")
			total_profit += sim.profit(book)
			total_served += book.served
			total_missed += book.missed
			opening_stock = inventory(s)
			opening_cash = s.cash
			if chain:
				for b in s.shops:
					check(b.last > 0, prefix + "profitable branch")
				check(s.winning == months, prefix + "profit streak")
		if s.won and win_day == -1:
			win_day = day
			check(sim.pause_requested, "win requests pause")
			sim.pause_requested = false
		if chain and day == 91:
			for i in 8:
				check(sim.action("repay"), "repay expansion debt")
			check(s.debt == 0 and not sim.action("repay"), "debt cleared")
		if day == 365:
			check(s.date.year == 2027 and s.date.month == 4 and s.date.day == 1, "one calendar year")
			print("%s year: profit %.2f, cash %.2f, served %d, missed %d, win day %d" %
				[strategy, total_profit, s.cash, total_served, total_missed, win_day])
	check(months == 13 and s.history.size() == 12, "rolling twelve-month history")
	check(win_day == (91 if chain else -1), strategy + " three full profitable months")

func test_failure(stockout: bool):
	var sim := fresh()
	var s := sim.s
	var strategy := "no restocking" if stockout else "minimum price"
	if stockout:
		check(sim.action("automatic"), "turn off replenishment")
	else:
		for i in 20:
			sim.action("price-")
		near(sim.active().price, 3.5, "price floor")
	for day in 365:
		next_day(sim)
		if s.lost:
			break
	print("%s: day %d, cash %.2f" % [strategy, s.day, s.cash])
	check(s.lost and s.cash < Sim.CREDIT_LIMIT, strategy + " crosses credit limit")
	if s.lost:
		var frozen := var_to_bytes(s)
		check(sim.tick() and not sim.action("loan") and not sim.build(Vector2i(4, 3), "sell", 0),
			strategy + " loss locks simulation")
		check(frozen == var_to_bytes(s), strategy + " loss freezes state")
