extends "res://ui/kit.gd"

var sim
var clock
var place := 0
var field := 0
var tool := ""
var rot := 0
var page := ""
var report_index := -1
var music := 40
var effects := 65
var menu := true
var started := false
var message := ""
var toast: Label
var hint: HBoxContainer
var scroll: ScrollContainer
var side
var s: Dictionary
var b: Dictionary

func location_names() -> Array:
	return [t("Restaurant","Εστιατόριο"),t("Farm","Φάρμα"),t("Livestock","Κτηνοτροφία"),t("Head office","Κεντρικά")]

func branch_name(i: int) -> String:
	return [t("Ladadika","Λαδάδικα"),t("Kalamaria","Καλαμαριά"),t("Toumba","Τούμπα")][i]

func names() -> Dictionary:
	return {"grill":t("Grill","Σχάρα"),"prep":t("Prep","Πάγκος"),"till":t("Till","Ταμείο"),
		"table":t("Table","Τραπέζι"),"sell":t("Sell","Πώληση"),"potato":t("Potatoes","Πατάτες"),
		"maize":t("Maize","Καλαμπόκι"),"beef":t("Beef","Βοδινό"),"":t("Fallow","Αγρανάπαυση")}

func onoff(v: bool):
	return t("On","Ναι") if v else t("Off","Όχι")

func redraw(keep_scroll := false):
	var old_y := 0
	if keep_scroll and is_instance_valid(scroll):
		old_y = scroll.scroll_vertical
	clear_ui()
	s = sim.s
	b = sim.active()
	if menu:
		title_screen()
	else:
		header()
		side_panel()
		footer()
		if old_y:
			scroll.set_deferred("scroll_vertical",old_y)
		if s.lost or (sim.pause_requested and s.won):
			ending()

func title_screen():
	var box := card(Rect2(-492,45,450,770),INK,30,true)
	if page=="credits":
		credits(box)
		return
	text(box,t("THESSALONIKI","ΘΕΣΣΑΛΟΝΙΚΗ")+"    /    2026",17,HONEY)
	text(box,"Pasture to Patty" if started else "Pasture\nto Patty",36 if started else 64,PAPER)
	text(box,t("From your first lunch rush to a chain of three profitable restaurants.",
		"Από το πρώτο μεσημεριανό σέρβις σε μια αλυσίδα τριών κερδοφόρων εστιατορίων."),20,MINT,true)
	space(box)
	if started:
		btn(box,t("Back to the game","Επιστροφή στο παιχνίδι"),"resume",HONEY,46)
		if not s.lost:
			btn(box,t("Save game","Αποθήκευση"),"save",PINE)
	if page == "confirm":
		btn(box,t("Discard progress and restart","Νέα αρχή χωρίς αποθήκευση"),"start",CLAY)
	else:
		btn(box,t("New business","Νέα επιχείρηση"),"new",PINE if started else HONEY,46)
	var r := row(box)
	btn(r,t("Load latest","Πρόσφατο"),"load",MINT)
	btn(r,t("Load manual","Χειροκίνητο"),"manual",MINT)
	btn(box,t("Language   /   Ελληνικά","Γλώσσα   /   English"),"language",PINE)
	for channel in ["music","effects"]:
		var is_music: bool = channel=="music"
		var line := row(box)
		var name = t("Music","Μουσική") if is_music else t("Effects","Εφέ")
		text(line,"%s   %d%%" % [name,music if is_music else effects],17,PAPER).custom_minimum_size.x = 190
		btn(line,"−",channel+"-",PINE,33)
		btn(line,"+",channel+"+",PINE,33)
	var last := row(box)
	btn(last,t("Credits","Συντελεστές"),"credits",PINE,36)
	btn(last,t("Exit","Έξοδος"),"quit",PINE,36)
	toast = text(box,message,15,HONEY,true)

func credits(box):
	text(box,t("Credits & licenses","Συντελεστές & άδειες"),24,HONEY)
	var info := RichTextLabel.new()
	info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info.selection_enabled = true
	box.add_child(info)
	var lines := PackedStringArray()
	for path in ["res://NOTICE.md","res://LICENSE"]:
		lines.append(FileAccess.get_file_as_string(path))
	lines.append(Engine.get_license_text())
	for entry in Engine.get_copyright_info():
		lines.append(entry.name)
		for part in entry.parts:
			lines.append("\n".join(part.copyright))
			lines.append(part.license)
	var licenses := Engine.get_license_info()
	for id in licenses:
		lines.append(id+"\n"+licenses[id])
	info.text = "\n\n".join(lines)
	btn(box,t("Back","Πίσω"),"menu",HONEY)
	toast = text(box,message,15,HONEY,true)

func header():
	var top := card(Rect2(20,18,984,76),INK,12)
	var bar := row(top,16)
	var logo := TextureRect.new()
	logo.texture = preload("res://icon.svg")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.custom_minimum_size = Vector2(50,50)
	bar.add_child(logo)
	text(bar,"Pasture to Patty",22,PAPER)
	space(bar)
	var datebox := stack(bar,0)
	text(datebox,func():return lang.date_text(s.date) + ("   /   " + t("Rain","Βροχή") if s.rain else ""),15,MINT)
	text(datebox,func():return "%02d:%02d" % [int(s.hour), s.block%6*10],21,PAPER)
	var cashbox := stack(bar,0)
	text(cashbox,t("AVAILABLE","ΔΙΑΘΕΣΙΜΑ"),14,MINT)
	text(cashbox,func():return money(s.cash),22,HONEY)
	var profitbox := stack(bar,0)
	text(profitbox,t("MONTHLY PROFIT","ΚΕΡΔΟΣ ΜΗΝΑ"),14,MINT)
	text(profitbox,func():return money(sim.profit(s.books)),22,PAPER)
	btn(bar,t("Menu","Μενού"),"menu",PINE)
	var nav := row(card(Rect2(20,106,740,56),INK,7))
	for i in 4:
		btn(nav,str(i+1)+"   "+location_names()[i],"place%d"%i,HONEY if place==i else PINE)
	var tools := row(card(Rect2(773,106,231,56),INK,7))
	btn(tools,t("Books","Βιβλία"),"books",HONEY if page=="books" else PINE)
	btn(tools,t("Save","Αποθ."),"save",PINE)

func side_panel():
	var shell := card(Rect2(-416,18,396,828),PAPER,20,true)
	shell.get_parent().anchor_bottom = 1.0
	shell.get_parent().offset_bottom = -18
	var top := row(shell)
	text(top,t("Accounts","Οικονομικά") if page=="books" else location_names()[place],26)
	space(top)
	btn(top,t("EL","EN"),"language",MINT,33)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shell.add_child(scroll)
	side = stack(scroll,9)
	if page=="books":
		reports()
		return
	match place:
		0: restaurant()
		1: crops()
		2: livestock()
		3: office()

func restaurant():
	var line := row(side)
	for i in s.shops.size():
		btn(line,branch_name(i),"shop%d"%i,HONEY if s.branch==i else MINT)
	if page=="build":
		band(side,t("Floor plan   /   10 × 8","Κάτοψη   /   10 × 8"))
		for kind in sim.COST:
			btn(side,names()[kind]+"   ·   "+money(sim.COST[kind]),"tool"+kind,HONEY if tool==kind else MINT)
		btn(side,t("Sell for 65%","Πώληση στο 65%"),"toolsell",HONEY if tool=="sell" else MINT)
		btn(side,t("R    Rotate","R    Περιστροφή")+"   %d°"%(90*rot),"rotate",PINE)
		text(side,t("Point at a free tile and click to install. Keep prep close to the grill and till. Missing any station stops service.",
			"Κάνε κλικ σε ελεύθερο τετράγωνο. Κράτα τον πάγκο κοντά στη σχάρα και το ταμείο. Χωρίς έναν από τους τρεις σταθμούς σταματά το σέρβις."),17,SOFT,true)
		stat(side,t("Meals / 10 min","Γεύματα / 10 λεπτά"),str(sim.capacity(b)))
		btn(side,t("Done","Τέλος"),"back",PINE)
		return
	band(side,t("Service   /   11:00 – 23:00","Σέρβις   /   11:00 – 23:00"))
	stat(side,t("Served today","Σήμερα"),func():return "%d   ·   %d %s" % [b.today,b.missed,t("lost","έφυγαν")])
	stat(side,t("Queue","Ουρά"),func():return "%d   /   %d %s" % [b.queue,sim.capacity(b),t("per 10m","ανά 10′")])
	stat(side,t("Reputation","Φήμη"),func():return "%d%%" % roundi(100*b.rating))
	stat(side,t("Chain stock","Απόθεμα αλυσίδας"),func():return str(sim.meals())+" "+t("meals","γεύματα"))
	band(side,t("Burger & fries   /   VAT incl.","Μπέργκερ & πατάτες   /   Με ΦΠΑ"))
	stepper(money(b.price,2),"price-","price+")
	band(side,t("Team & layout","Ομάδα & διάταξη"))
	stepper("%d  %s" % [b.staff,t("employees","άτομα")],"fire","hire")
	btn(side,t("Rota: ","Βάρδια: ")+[t("Lunch","Μεσημέρι"),t("Balanced","Ισορροπία"),t("Dinner","Βράδυ")][b.shift],"shift")
	stat(side,t("Fixed costs / day","Πάγια / ημέρα"),money(sim.daily_fixed(s.branch)))
	btn(side,t("Edit floor plan","Αλλαγή διάταξης"),"build",PINE)
	band(side,t("Direct supply","Άμεσες προμήθειες"))
	supplies()

func supplies():
	var line := row(side)
	btn(line,t("Beef","Βοδινό")+" 40 kg","beef")
	btn(line,t("Potato","Πατάτα")+" 60 kg","fries")
	stat(side,t("Order cost","Κόστος αγοράς"),money(sim.quote("beef")*40)+"   /   "+money(sim.quote("potato")*60))
	btn(side,t("Nightly restock: ","Αυτόματη αγορά: ")+onoff(s.auto),"automatic",PINE)

func stepper(title: String,minus: String,plus: String):
	var line := row(side)
	btn(line,"−",minus)
	var l := text(line,title,21)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = 174
	btn(line,"+",plus)

func crops():
	band(side,t("Field   /   0.12 ha each","Αγρός   /   1,2 στρέμματα"))
	var line := row(side)
	for i in 4:
		btn(line,str(i+1),"field%d"%i,HONEY if field==i else MINT)
	var f = s.fields[field]
	stat(side,t("Crop","Καλλιέργεια"),names()[f.crop])
	if f.crop=="":
		btn(side,t("Sow maize","Σπορά καλαμποκιού")+"   ·   "+money(180),"maize",PINE)
		btn(side,t("Plant potatoes","Φύτευση πατάτας")+"   ·   "+money(490),"potato",PINE)
	else:
		stat(side,t("Growth","Ανάπτυξη"),"%d%%" % floori(100*f.growth))
		stat(side,t("Estimated yield","Εκτίμηση σοδειάς"),lang.num(sim.yield_kg(f))+" kg")
		btn(side,t("Harvest to storage","Συγκομιδή για αποθήκευση"),"harvest",HONEY if f.growth>=1 else MINT)
	btn(side,t("Irrigation: ","Άρδευση: ")+onoff(f.water)+"   ·   "+money(1.7,2)+t("/dry day","/ξηρή μέρα"),"water")
	text(side,t("Potatoes need 92 growing days, maize 112. Winter slows growth. Irrigate during summer and harvest promptly to protect yield.",
		"Οι πατάτες θέλουν 92 μέρες ανάπτυξης, το καλαμπόκι 112. Ο χειμώνας επιβραδύνει την ανάπτυξη. Πότιζε το καλοκαίρι και μάζεψε τη σοδειά εγκαίρως."),17,SOFT,true)
	band(side,t("Storage   /   daily spoilage","Αποθήκη   /   ημερήσια φύρα"))
	for item in ["maize","potato","beef"]:
		stock_line(item)
	text(side,t("Loss per day: 0.1% grain, 0.6% potatoes, 0.9% chilled beef.","Απώλειες: 0,1% σιτηρά, 0,6% πατάτες, 0,9% βοδινό ανά ημέρα."),16,SOFT,true)
	btn(side,t("Extra cooling: ","Έξτρα ψύξη: ")+onoff(s.cold)+"  ·  "+money(12)+t("/day","/ημέρα"),"cold")
	text(side,t("Cuts beef and potato losses by 65%.","Μειώνει τη φύρα κρέατος και πατάτας κατά 65%."),16,SOFT,true)

func stock_line(item: String):
	stat(side,names()[item],func():return lang.num(s.stock[item],1)+" kg")

func livestock():
	band(side,t("Herd   /   average per head","Κοπάδι   /   μέσος όρος"))
	stat(side,t("Cattle / spaces","Βοοειδή / θέσεις"),"%d / %d" % [s.herd,8*s.pens])
	stat(side,t("Live weight","Ζων βάρος"),lang.num(s.kg,1)+" kg" if s.herd else "—")
	stat(side,t("Health","Υγεία"),"%d%%"%roundi(s.health*100))
	stock_line("maize")
	btn(side,t("Feed: ","Τροφή: ")+[t("Lean","Λιτή"),t("Normal","Κανονική"),t("Rich","Πλούσια")][s.ration]+"   ·   "+lang.num([1.8,3.2,4.1][s.ration],1)+" kg","ration")
	btn(side,t("Vet visit","Κτηνίατρος")+"   ·   "+money(30*s.herd),"vet")
	btn(side,t("Buy calf","Αγορά μοσχαριού")+"   ·   "+money(820),"calf")
	btn(side,t("Add pen","Νέα περίφραξη")+"   ·   "+money(6500),"pens")
	band(side,t("Cold chain","Ψυκτική αλυσίδα"))
	text(side,t("Processing starts at 500 kg. Allow three days for delivery. Shortfalls in grain are bought automatically.",
		"Επεξεργασία από τα 500 kg. Παράδοση σε τρεις ημέρες. Αν λείπει καλαμπόκι η αγορά γίνεται αυτόματα."),17,SOFT,true)
	btn(side,t("Process one head","Επεξεργασία ενός ζώου")+"   ·   "+money(245),"process",PINE)
	stock_line("beef")
	for load in s.deliveries:
		stat(side,t("Delivery","Παράδοση")+"   "+lang.date_text(sim.calendar(load.day)),lang.num(load.kg)+" kg")

func office():
	band(side,t("Thessaloniki   /   expansion","Θεσσαλονίκη   /   επέκταση"))
	for i in s.shops.size():
		var sh = s.shops[i]
		stat(side,branch_name(i),func():return money(sh.sales-sh.costs))
	if s.shops.size()<3:
		var i: int = s.shops.size()
		btn(side,t("Open ","Νέο: ")+branch_name(i)+"   ·   "+money(sim.c.branch_cost_eur[i]),"expand",HONEY)
	stat(side,t("Profitable months","Κερδοφόροι μήνες"),"%d / 3"%mini(3,s.winning))
	text(side,t("Every shop and the group must be profitable for three full months in a row.",
		"Και τα τρία καταστήματα και ο όμιλος πρέπει να έχουν κέρδος για τρεις πλήρεις μήνες στη σειρά."),16,SOFT,true)
	band(side,t("Procurement & growth","Προμήθειες & ανάπτυξη"))
	stat(side,t("Beef / kg","Βοδινό / kg"),money(sim.quote("beef"),2))
	if s.contract:
		stat(side,t("Fixed prices","Σταθερές τιμές"),str(s.contract)+t(" days"," ημέρες"))
	else:
		btn(side,t("Term: ","Διάρκεια: ")+str(s.term)+t(" days"," ημέρες")+"  ·  "+str(roundi(sim.contract_factor()*100))+t("% of base","% βάσης"),"term")
		btn(side,t("Sign contract","Υπογραφή σύμβασης")+"   "+money(sim.contract_cost()),"contract")
	btn(side,t("Advertise • 7 days","Διαφήμιση • 7 ημέρες")+"   "+money(680) if not s.ads else t("Campaign: ","Καμπάνια: ")+str(s.ads)+t(" days"," ημέρες"),"ads")
	supplies()
	band(side,t("Credit   /   7.4% APR","Πίστωση   /   7,4% ετησίως"))
	stat(side,t("Loan balance","Υπόλοιπο"),money(s.debt))
	var line := row(side)
	btn(line,t("Borrow ","Δάνειο ")+money(10000),"loan")
	btn(line,t("Repay ","Πληρωμή ")+money(10000),"repay")
	btn(side,t("View accounts","Λογαριασμοί"),"books",PINE)

func reports():
	var i := report_index
	var a = s.books if i<0 else s.history[i]
	stepper(t("This month","Τρέχων μήνας") if i<0 else lang.date_text(a.date),"older","newer")
	band(side,t("Profit & loss","Αποτελέσματα"))
	var labels := {"sales":t("Net revenue","Καθαρές πωλήσεις"),"vat":t("VAT set aside","ΦΠΑ εκτός τζίρου"),
		"food":t("Food & packaging","Υλικά & συσκευασία"),"payroll":t("Payroll","Μισθοδοσία"),
		"rent":t("Rent & overhead","Ενοίκιο & πάγια"),"farm":t("Farm & contracts","Φάρμα & συμβάσεις"),
		"fees":t("Delivery & card fees","Διανομή & κάρτες"),
		"marketing":t("Marketing","Διαφήμιση"),"interest":t("Interest","Τόκοι"),"waste":t("Spoilage","Φύρα")}
	for key in labels:
		account_line(a,key,labels[key])
	stat(side,t("Operating result","Αποτέλεσμα"),func():return money(sim.profit(a),2))
	stat(side,t("Margin","Περιθώριο"),func():return lang.num(100*sim.profit(a)/a.sales,1)+"%" if a.sales>0 else "—")
	stat(side,t("Served / lost","Πελάτες / απώλειες"),func():return "%d / %d"%[a.served,a.missed])
	if i+1 < s.history.size():
		var prev = s.history[i+1]
		stat(side,t("Profit change","Μεταβολή κέρδους"),func():return money(sim.profit(a)-sim.profit(prev)))
		var why := ""
		var biggest := 0.0
		for key in labels:
			if key == "vat":
				continue
			var change: float = (a[key]-prev[key])*(1 if key=="sales" else -1)
			if absf(change)>absf(biggest):
				biggest = change
				why = labels[key]
		stat(side,t("Main driver","Κύρια αιτία"),why+"  "+money(biggest))
	band(side,t("Cash movements","Ταμειακές ροές"))
	account_line(a,"opening",t("Opening cash","Αρχικό ταμείο"))
	account_line(a,"purchases",t("Stock purchases","Αγορές αποθέματος"))
	account_line(a,"capital",t("Investments","Επενδύσεις"))
	account_line(a,"finance",t("Principal paid (− drawn)","Κεφάλαιο (− λήψη)"))
	stat(side,t("Closing cash","Τελικό ταμείο"),func():return money(a.get("closing",s.cash)))
	btn(side,t("Back","Πίσω"),"back",PINE)

func account_line(a: Dictionary,key: String,title: String):
	stat(side,title,func():return money(a[key],2))

func footer():
	var strip := card(Rect2(20,-100,984,82),INK,12,false,true)
	var line := row(strip)
	for i in 5:
		btn(line,[t("Pause","Παύση"),"1×","5×","30×",t("Next event","Γεγονός")][i],"speed%d"%i,HONEY if clock.speed==i else PINE,50)
	space(line)
	text(line,t("RMB orbit   /   Wheel zoom   /   MMB pan","Δεξί: στροφή   /   Ροδέλα: ζουμ & κίνηση"),15,MINT)
	var tips := card(Rect2(20,-170,984,58),PAPER,12,false,true)
	toast = text(tips,message,17,CLAY,true)
	toast.visible = not message.is_empty()
	hint = row(tips)
	hint.visible = message.is_empty()
	text(hint,func():return guidance(),17,INK,true)
	if s.guide < 5:
		btn(hint,t("Skip","Παράλειψη"),"skip",MINT,32).size_flags_horizontal = Control.SIZE_SHRINK_END

func guidance() -> String:
	if s.cash<3000:
		return t("Cash warning: insolvency below −€5,000. Borrow or cut costs.","Κίνδυνος: χρεοκοπία κάτω από −5.000 €. Δανείσου ή μείωσε το κόστος.")
	if sim.meals()==0:
		return t("Out of stock. Order beef or potatoes now.","Εξαντλήθηκε το απόθεμα. Παράγγειλε βοδινό ή πατάτες.")
	return [
		t("1 / 5    Set a meal price using − or +. Your doors open at 11:00.","1 / 5    Όρισε τιμή με − ή +. Ανοίγεις στις 11:00."),
		t("2 / 5    Choose a rota for your first shift in the restaurant.","2 / 5    Διάλεξε την πρώτη βάρδια στο εστιατόριο."),
		t("3 / 5    Visit the farm and sow your first field.","3 / 5    Πήγαινε στη φάρμα και σπείρε τον πρώτο αγρό."),
		t("4 / 5    Visit Livestock and choose a feed ration.","4 / 5    Πήγαινε στην κτηνοτροφία και διάλεξε τροφή."),
		t("5 / 5    Open Books to check your costs and sales.","5 / 5    Άνοιξε τα βιβλία για έλεγχο κόστους και πωλήσεων."),
		t("Goal: three profitable shops for three full months.   Space: pause   /   1–4: locations","Στόχος: τρία κερδοφόρα καταστήματα για τρεις μήνες.   Space: παύση   /   1–4: χώροι")
	][s.guide]

func ending():
	var box := card(Rect2(240,295,550,235),INK,24)
	text(box,t("Insolvent","Χρεοκοπία") if s.lost else t("A thriving chain","Η αλυσίδα πέτυχε"),34,HONEY)
	text(box,t("Your overdraft exceeded €5,000.","Η υπερανάληψη ξεπέρασε τα 5.000 €.") if s.lost else t("Three profitable shops, three months running.","Τρία κερδοφόρα καταστήματα για τρεις συνεχόμενους μήνες."),20,PAPER,true)
	space(box)
	btn(box,t("Main menu","Κεντρικό μενού") if s.lost else t("Keep playing","Συνέχεια"),"menu" if s.lost else "endless",HONEY)
