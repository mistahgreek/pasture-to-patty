extends RefCounted

signal midnight
signal notice(code: String)
signal sale

const COST = {"grill":3200,"till":980,"prep":1250,"table":230}
const OPENING = "2026-04-01"
const CREDIT_LIMIT = -5000.0
var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/economy_gr.json"))
var c: Dictionary = config.scenario_estimates
var facts: Dictionary = config.observations
var rng := RandomNumberGenerator.new()
var s: Dictionary
var pause_requested := false

func _init():
	c.beef_wholesale_eur_kg = facts.carcass_eur_kg/c.carcass_to_meat + c.processing_and_delivery_eur_kg

func ledger() -> Dictionary:
	return {"sales":0.0,"vat":0.0,"food":0.0,"payroll":0.0,"rent":0.0,"farm":0.0,
		"marketing":0.0,"waste":0.0,"interest":0.0,"purchases":0.0,"capital":0.0,
		"finance":0.0,"fees":0.0,"served":0,"missed":0,"opening":0.0}

func shop() -> Dictionary:
	return {"price":6.9,"staff":5,"shift":1,"queue":0,"today":0,"missed":0,
		"rating":0.78,"served":0,"sales":0.0,"costs":0.0,"last":0.0,"days":0,"due":0.0,
		"layout":[{"kind":"grill","x":3,"z":1,"rot":0},{"kind":"prep","x":5,"z":1,"rot":0},
		{"kind":"till","x":4,"z":3,"rot":0},{"kind":"table","x":2,"z":5,"rot":1},
		{"kind":"table","x":7,"z":5,"rot":3},{"kind":"table","x":7,"z":3,"rot":3}]}

func empty_field() -> Dictionary:
	return {"crop":"","growth":0.0,"quality":1.0,"water":false,"ripe":0}

func start(seed_value := 718):
	rng.seed = seed_value
	s = {"version":1,"day":0,"block":63,"hour":10.5,"date":calendar(0),"rain":false,
		"cash":c.opening_cash_eur,"debt":0.0,"shops":[shop()],"branch":0,
		"fields":[empty_field(),empty_field(),empty_field(),empty_field()],
		"pens":1,"herd":6,"kg":428.0,"health":0.94,"ration":1,"deliveries":[],
		"stock":{"beef":85.0,"potato":150.0,"maize":400.0},"cost":{"beef":c.beef_wholesale_eur_kg,
		"potato":c.potato_wholesale_eur_kg,"maize":c.maize_eur_kg},
		"market":1.0,"contract":0,"term":30,"cold":false,"ads":0,"auto":true,"books":ledger(),"history":[],
		"winning":0,"won":false,"lost":false,"guide":0,"rng":rng.state}
	s.books.opening = s.cash
	pause_requested = false

func restore(state: Dictionary):
	s = state
	rng.state = s.rng
	pause_requested = false

func calendar(day: int) -> Dictionary:
	return Time.get_date_dict_from_unix_time(Time.get_unix_time_from_datetime_string(OPENING) + day * 86400)

func active() -> Dictionary:
	return s.shops[s.branch]

# Inventory purchases affect cash at receipt, but profit only at consumption.
# Farm inputs are expensed directly; own harvest joins inventory at zero book cost.
func profit(b: Dictionary) -> float:
	return b.sales-b.food-b.payroll-b.rent-b.farm-b.marketing-b.waste-b.interest-b.fees

func pay(category: String, amount: float):
	s.cash -= amount
	s.books[category] += amount

func add_stock(item: String, kg: float, value := 0.0):
	var old: float = s.stock[item]
	s.cost[item] = (old * s.cost[item] + value) / (old + kg)
	s.stock[item] += kg

func consume(item: String, kg: float, category: String) -> float:
	var amount := minf(s.stock[item],kg)
	var value: float = s.cost[item] * amount
	s.stock[item] -= amount
	s.books[category] += value
	return value

func quote(item: String) -> float:
	var factor: float = contract_factor() if s.contract else s.market
	return float({"beef":c.beef_wholesale_eur_kg,"potato":c.potato_wholesale_eur_kg,"maize":c.maize_eur_kg}[item]) * factor

func contract_factor() -> float:
	return 0.94 if s.term==30 else 0.90

func contract_cost() -> float:
	return 380.0 if s.term==30 else 1740.0

func buy(item: String, kg: float):
	var cost := quote(item) * kg
	pay("purchases",cost)
	add_stock(item,kg,cost)

func meals() -> int:
	return floori(minf(s.stock.beef / c.patty_kg,s.stock.potato / c.potatoes_per_meal_kg))

func wage() -> float:
	return facts.monthly_salary_floor_eur * c.salary_premium * c.salary_payments_per_year * c.employer_multiplier / 365.0

func daily_fixed(i: int) -> float:
	return s.shops[i].staff * wage() + c.rent_monthly_eur[i]*12.0/365 + c.utilities_insurance_maintenance_daily_eur

func shift_staff(b: Dictionary) -> int:
	var bonus := int(b.shift == 0 and s.hour < 16 or b.shift == 2 and s.hour >= 16)
	var penalty := int(b.shift == 0 and s.hour >= 16 or b.shift == 2 and s.hour < 16)
	return clampi(roundi(b.staff * 0.6) + bonus - penalty,0,b.staff)

func equipment(b: Dictionary) -> Dictionary:
	var groups := {"grill":[],"prep":[],"till":[],"table":[]}
	for e in b.layout:
		groups[e.kind].append(Vector2(e.x,e.z))
	return groups

func capacity(b: Dictionary) -> int:
	var eq := equipment(b)
	if eq.grill.is_empty() or eq.prep.is_empty() or eq.till.is_empty():
		return 0
	var walk := 100.0
	for g in eq.grill:
		for p in eq.prep:
			for t in eq.till:
				walk = minf(walk,g.distance_to(p)+p.distance_to(t))
	var stations := mini(eq.grill.size()*8,mini(eq.prep.size()*10,eq.till.size()*7))
	return floori(minf(stations,shift_staff(b)*2.6/(1.0+maxf(0,walk-3)*0.09)))

func find_tile(cell: Vector2i) -> int:
	for i in active().layout.size():
		var e = active().layout[i]
		if e.x == cell.x and e.z == cell.y:
			return i
	return -1

func valid(cell: Vector2i,kind: String) -> bool:
	if not Rect2i(0,0,10,8).has_point(cell):
		return false
	if kind == "sell":
		return find_tile(cell) != -1
	return COST.has(kind) and find_tile(cell) < 0 and s.cash >= COST[kind]

func build(cell: Vector2i,kind: String,rot: int) -> bool:
	if s.lost or not valid(cell,kind):
		return false
	if kind == "sell":
		var old = active().layout.pop_at(find_tile(cell))
		pay("capital",-COST[old.kind]*0.65)
	else:
		pay("capital",COST[kind])
		active().layout.append({"x":cell.x,"z":cell.y,"kind":kind,"rot":rot})
	return true

func serve(index: int):
	var b: Dictionary = s.shops[index]
	var peak := 1.0 + 1.65*exp(-pow((s.hour-14)/1.55,2)) + 1.4*exp(-pow((s.hour-20)/1.75,2))
	var demand: float = 1.92*peak*c.footfall_scale[index]*pow(6.90/b.price,2.6)*(0.35+0.9*b.rating)
	demand *= (1.21 if s.ads else 1.0) * (0.86 if s.rain else 1.0)
	demand *= 1.2 if s.date.weekday in [0,6] else 1.0
	demand *= 0.78 + minf(0.30, equipment(b).table.size()*0.07)
	b.queue += floori(demand * rng.randf_range(0.5,1.5) + rng.randf())
	var count := mini(b.queue,mini(capacity(b),meals()))
	var gross: float = count * b.price
	var net: float = gross/(1+facts.restaurant_food_vat)
	s.cash += net # VAT is reserved immediately, never spendable.
	s.books.sales += net
	s.books.vat += gross-net
	b.sales += net
	b.due += net*c.blended_delivery_and_payment_rate
	var food := consume("beef",count*c.patty_kg,"food") + consume("potato",count*c.potatoes_per_meal_kg,"food")
	var extras: float = c.bun_toppings_packaging_eur * count
	pay("food",extras)
	b.costs += food + extras
	b.today += count
	b.served += count
	s.books.served += count
	b.queue -= count
	var left := maxi(0,b.queue - (0 if meals() == 0 or s.block == 137 else 8))
	b.queue -= left
	b.missed += left
	s.books.missed += left
	b.rating = clampf(b.rating + (0.86-b.rating)*0.012 - left*0.004,0.12,1.0)
	if count and index == s.branch:
		sale.emit()

func tick() -> bool:
	if s.lost:
		return true
	var event := false
	if s.block >= 66 and s.block < 138:
		for i in s.shops.size():
			serve(i)
	s.block += 1
	if s.block == 144:
		s.block = 0
		s.day += 1
		var tomorrow := calendar(s.day)
		event = end_day(tomorrow.day == 1)
		s.date = tomorrow
		s.rain = rng.randf() < (0.11 if s.date.month in [6,7,8] else 0.29)
		s.market = clampf(s.market*0.90 + 0.10 + rng.randf_range(-0.055,0.055),0.78,1.34)
	s.hour = s.block / 6.0
	s.rng = rng.state
	if s.cash < CREDIT_LIMIT:
		s.lost = true
		notice.emit("lost")
	if s.block == 0 and not s.lost:
		midnight.emit()
	return event or s.lost

func end_day(month_end: bool) -> bool:
	for i in s.shops.size():
		var b: Dictionary = s.shops[i]
		b.costs += daily_fixed(i)+b.due
		pay("fees",b.due)
		b.due = 0.0
		pay("payroll",wage()*b.staff)
		pay("rent",daily_fixed(i)-wage()*b.staff)
		b.days += 1
		b.today = 0
		b.missed = 0
	pay("interest",s.debt*c.annual_loan_rate/365)
	pay("farm",42.0 + 6.0*s.pens)
	if s.cold:
		pay("farm",12.0)
	for item in s.stock:
		var rate: float = {"beef":0.009,"maize":0.001,"potato":0.006}[item]
		if s.cold and item!="maize":
			rate *= 0.35
		consume(item,s.stock[item]*rate,"waste")
	var event := grow()
	if cattle():
		event = true
	for delivery in s.deliveries.duplicate():
		if delivery.day == s.day:
			add_stock("beef",delivery.kg)
			s.deliveries.erase(delivery)
			notice.emit("truck")
			event = true
	if s.auto:
		for item in ["beef","potato"]:
			var target: float = (72.0 if item=="beef" else 112.0)*s.shops.size()
			if s.stock[item] < target * 0.62:
				buy(item,target-s.stock[item])
	s.contract = maxi(0,s.contract-1)
	s.ads = maxi(0,s.ads-1)
	if month_end:
		close_books()
		event = true
	if s.cash < 3000:
		notice.emit("low")
		event = true
	return event

func close_books():
	var success: bool = s.shops.size() >= 3 and profit(s.books)>0
	for b in s.shops:
		b.last = b.sales-b.costs
		if b.last <= 0 or b.days < s.date.day:
			success = false
		b.sales = 0.0
		b.costs = 0.0
		b.served = 0
		b.days = 0
	s.winning = s.winning+1 if success else 0
	s.books.date = s.date
	s.books.closing = s.cash
	s.history.push_front(s.books)
	if s.history.size()>12:
		s.history.pop_back()
	s.books = ledger()
	s.books.opening = s.cash
	if s.winning>=3 and not s.won:
		s.won = true
		pause_requested = true
		notice.emit("won")
	else:
		notice.emit("month")

func grow() -> bool:
	var event := false
	for f in s.fields:
		if f.crop == "":
			continue
		if f.growth >= 1:
			f.ripe += 1
			f.quality = maxf(0.1,f.quality*0.965)
			continue
		var winter: bool = s.date.month in [11,12,1,2]
		var dry: bool = not s.rain and s.date.month in [6,7,8,9]
		if f.water and not s.rain:
			pay("farm",1.7)
		f.quality = maxf(0.2,f.quality - (0.009 if winter else (0.005 if dry and not f.water else 0.0)))
		var days := 112.0 if f.crop=="maize" else 92.0
		f.growth = minf(1,f.growth + (0.47 if winter else 1.0)/days)
		if f.growth >= 1-1e-9:
			f.growth = 1.0
			notice.emit("harvest")
			event = true
	return event

func yield_kg(f: Dictionary) -> float:
	return c.plot_hectares*f.quality*(facts.maize_kg_ha if f.crop=="maize" else facts.potato_kg_ha)

func cattle() -> bool:
	if not s.herd:
		return false
	var feed: float = s.herd * [1.8,3.2,4.1][s.ration]
	var shortfall := maxf(0,feed-s.stock.maize)
	if shortfall > 0:
		buy("maize",shortfall)
	consume("maize",feed,"farm")
	pay("farm",s.herd*(1.45 + 0.28*s.ration)) # forage, supplements and care
	s.health = clampf(s.health + [-0.005,0.001,0.003][s.ration] - (0.002 if s.rain else 0.0),0.38,1.0)
	var previous: float = s.kg
	s.kg = minf(680,s.kg + [0.55,1.02,1.29][s.ration]*s.health)
	if previous < 500 and s.kg >= 500:
		notice.emit("ready")
		return true
	return false

func charge(key: String,amount: float) -> bool:
	if amount > s.cash:
		return false
	pay(key,amount)
	return true

func action(key: String,field := 0) -> bool:
	if s.lost:
		return false
	var b := active()
	var f: Dictionary = s.fields[field]
	match key:
		"price+","price-":
			b.price = snappedf(clampf(b.price + (0.2 if key=="price+" else -0.2),3.5,13.9),0.1)
		"hire","fire":
			b.staff = clampi(b.staff + (1 if key=="hire" else -1),1,15)
		"shift": b.shift = (b.shift+1)%3
		"maize","potato":
			if f.crop != "" or not charge("farm",180 if key=="maize" else 490):
				return false
			f.crop = key
		"water": f.water = not f.water
		"harvest":
			if f.growth < 1:
				return false
			add_stock(f.crop,yield_kg(f))
			s.fields[field] = empty_field()
		"ration": s.ration = (s.ration+1)%3
		"vet":
			if not s.herd or not charge("farm",s.herd*30):
				return false
			s.health = 1.0
		"pens":
			if s.pens>=4 or not charge("capital",6500):
				return false
			s.pens += 1
		"calf":
			if s.herd >= s.pens*8 or not charge("farm",820):
				return false
			s.kg = (s.kg*s.herd+265.0)/(s.herd+1)
			s.herd += 1
		"process":
			if s.herd == 0 or s.kg < 500 or not charge("farm",245):
				return false
			s.herd -= 1
			s.deliveries.append({"kg":s.kg*c.live_to_saleable_beef,"day":s.day+3})
		"automatic": s.auto = not s.auto
		"beef","fries":
			var item := "beef" if key=="beef" else "potato"
			var kg := 40 if key=="beef" else 60
			if s.cash < quote(item)*kg:
				return false
			buy(item,kg)
		"cold": s.cold = not s.cold
		"term":
			if s.contract:
				return false
			s.term = 90 if s.term==30 else 30
		"contract":
			if s.contract or not charge("farm",contract_cost()):
				return false
			s.contract = s.term
		"ads":
			if s.ads or not charge("marketing",680):
				return false
			s.ads = 7
		"loan":
			if s.debt>=80000:
				return false
			s.debt += 10000
			pay("finance",-10000)
		"repay":
			if s.debt<=0 or not charge("finance",10000):
				return false
			s.debt -= 10000
		"expand":
			if s.shops.size()>=3 or not charge("capital",c.branch_cost_eur[s.shops.size()]):
				return false
			s.branch = s.shops.size()
			s.shops.append(shop())
		_: return false
	return true
