extends "res://scripts/interface.gd"

const NAMES={"doc":"委托档案","phone":"遗留手机","pc":"笔记本与云盘","guest":"林小满","mail":"车头邮件","cut":"工作群","cache":"回收站","sms":"站台通知","real":"末排书包","rec":"康复机","card":"冰箱贴","marks":"餐桌","photo":"家庭相册","woman":"林小满","bag":"黄书包"}
const JOURNAL={
"doc":"06.12　林素琴因病去世。她要求销毁中风后所有练声录音和副本，不能交给小满。",
"phone":"06.18　白鹭桥更名当晚，车载机已经在用她的声音报站。",
"pc":"06.19　笔记本和云盘已接入。家属试听《小满站》来自回声配音。",
"guest":"小满在寻找小时候母亲为她一人报的站。",
"mail":"06.17　白鹭桥与家属试听属于同一合成批次，两份均生成于死者离世后。",
"cut":"回声配音用 11 秒录音作授权凭证。问句和回答间有一处杂音。",
"cache":"回访登记时长为 47 秒。需要配对康复机，恢复缺失的 36 秒。",
"rec":"设备 H-17，三角、圆、双线。同步记录显示样本流向了回声配音。",
"card":"沟通卡和小满的演示一致。一下是好，两下是不要。",
"marks":"老木桌上有两个磨得发白的指节印。",
"photo":"旧照背面写着「坐过了三站，她还舍不得叫醒我。」",
"woman":"小满为免费康复设备勾选了「参与语音改善计划」。",
"paper":"纸质项目说明只允许将样本送往康复师处。",
"paired":"已配对 H-17，云盘缓存可读。",
"review":"47 秒原带里有两个不同的问题，第一问之后才是「同意」。",
"oppose":"林素琴同意给康复师听，敲了两下拒绝报新站。制作方移接了回答。",
"sms":"剪辑师周原请求叫停明早六点的下发。另有一支未同步的旧录音笔。",
"scan":"已接入书包里的录音笔，末排出现了一段本地练习。",
"real":"林素琴亲口录下「小满站」。原声也在委托要求销毁的范围内。"}
const MODES=["全部删除","全部保留","部分删除","加密封存","移交家属","移交警方","公　开"]
const GROUPS=["A　康复练声原件","B　回访原带、剪辑与下发单","C　周原的身份与求助私信","D　托管声库、密钥与合成试听","A₂　私人留言《小满站》"]
const ENDINGS=["无人到站","永不终止的声音","被允许的记忆","停驶","小满站","沉默的证人","全城都听见了"]
var g={}
var history=[]
var path="user://laststop.json"
var order=[]
var guess=[]
var mode=0
var erased=[]
var checkpoint={}
var page=0
var hint=""
var current="office"
var test_mode=false

func close_game(status=0):
	if frozen:return
	frozen=true
	set_process(false)
	world.active=false
	ui.mouse_filter=Control.MOUSE_FILTER_STOP
	for p in [voice,rain,music,sfx]:
		p.stream_paused=false
		p.stop()
		p.stream=null
	await get_tree().create_timer(.32).timeout
	get_tree().quit(status)

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST:close_game()

func _ready():
	get_tree().auto_accept_quit=false
	init_ui()
	world.arrived.connect(inspect)
	test_mode="--verify" in OS.get_cmdline_user_args() or "--gallery" in OS.get_cmdline_user_args()
	if test_mode:
		path="user://test_only.json"
		world.testing=true
		get_viewport().gui_disable_input=true
	elif FileAccess.file_exists(path):
		var data=JSON.parse_string(FileAccess.get_file_as_string(path))
		if data is Dictionary:
			checkpoint=data.get("save",{})
			history=data.get("history",[])
			song_on=data.get("music",true)
			quiet=data.get("mute",false)
			sound_settings()
	title()
	if test_mode: call_deferred("verify")

func save_game():
	checkpoint=g.duplicate(true)
	store_file()

func store_file():
	var f=FileAccess.open(path,FileAccess.WRITE)
	if f:f.store_string(JSON.stringify({"save":checkpoint,"history":history,"music":song_on,"mute":quiet}))

func has(k):return g.get(k,false)
func complete(keys):
	for k in keys:
		if not has(k):return false
	return true

func title():
	clear("title")
	world.memories.clear()
	pic(-1)
	gradient(0,0,940,720,"03131bd9","03131b00")
	gradient(0,470,1280,250,"04121a00","04121aad",true)
	rain_fx()
	rect(91,130,36,2,GOLD)
	txt("L A S T   S T O P    /    0 1",143,116,554,30,16,GOLD,2)
	txt("人生删除事务所",85,168,737,109,78,PAPER,1)
	txt("第 一 章      到 站 叫 我",94,298,487,48,27,PAPER,1)
	rect(94,365,383,1,"dfbd8466")
	var resume=not checkpoint.is_empty()
	btn("继续调查       →" if resume else "开 始 调 查       →",94,402,242,55,resume_game if resume else start,1,21)
	if resume:btn("重新开始",349,402,132,55,confirm_reset,3)
	btn("回执簿   %d / 7"%history.size(),94,475,151,45,archive,3,16)
	btn("设置",254,475,100,45,settings.bind(title),3,16)
	btn("退出",364,475,100,45,close_game,3,16)
	txt("雨夜  23:47     /     白鹭桥方向",94,642,500,34,16,"c2ceca")
	default_action=resume_game if resume else start

func confirm_reset():
	card("存档管理","重新开始调查？","将覆盖当前调查进度。已经解锁的结局回执仍然保留。",0,[["确认重新开始",start]],"",title)

func resume_game():
	g=checkpoint.duplicate(true)
	current=g.get("room","office")
	enter(current)

func start():
	g={"room":"office","links":[],"tags":{},"position":{}}
	current="office"
	world.memories.clear()
	save_game()
	cinematic(0)

func cinematic(i):
	var seq=[
	[-1,"23:47   /   17 路末班车","车载广播","「下一站，白鹭桥。」","bridge"],
	[-1,"06.18   /   雨夜","林小满","站牌上的保护膜刚刚撕下来。\n可这个声音……我上周才参加过她的葬礼。",""],
	[0,"06.19   /   人生删除事务所","林小满","我妈林素琴，给这座城报了二十年的站。\n白鹭桥是昨天才改的名。是谁还在用她的声音？",""],
	[0,"委托  017   /   许照","许照","我和沈砚会一起查。我去看她留下的东西，\n他进数据里找答案。先让我看看她签的委托书。",""]]
	var row=seq[i]
	clear("cinema",enter.bind("office"))
	pic(row[0])
	if i<2:rain_fx()
	gradient(0,278,1280,442,"06151b00","041117ff",true)
	txt(row[1],74,431,680,31,17,TEAL)
	txt(row[2],72,470,510,52,32,GOLD,1)
	txt(row[3],74,537,890,102,23)
	btn("跳过开场",1114,41,121,37,enter.bind("office"),3,15)
	default_action=cinematic.bind(i+1) if i<3 else enter.bind("office")
	btn("继续    →" if i<3 else "接手委托   →",992,571,204,52,default_action,1)
	if row[4]!="":play(row[4])

func card(sub,head,body,art,choices,sound="",leave=hud):
	clear("card",leave)
	pic(art,0,0,650,720)
	gradient(297,0,353,720,"06172000","091a23")
	rect(649,0,631,720,"091a23")
	gradient(0,496,648,224,"06172000","061720bd",true)
	txt("CASE    /    017     +     "+sub,610,83,552,32,16,TEAL)
	txt(head,607,130,618,63,38,PAPER,1)
	rect(611,210,538,1,"4e6265")
	var n=txt(body,610,236,556,238,21)
	n.vertical_alignment=VERTICAL_ALIGNMENT_TOP
	if sound!="":player(sound,610,453,556)
	for i in range(choices.size()):
		var choice=choices[i]
		btn(choice[0],610,572+i*59,556,49,choice[1],1 if i==0 else 0,19)
	if choices.size()==1: default_action=choices[0][1]
	btn("返回  ESC",1108,29,122,37,leave,3,15)

func collect(key,head,body,art=0,sound="",action="收入案卷   →"):
	card("现场记录" if current!="bus" else "数据审查",head,body,art,[[action,found.bind(key)]],sound)

func found(key):
	g[key]=true
	tone("found")
	if key=="cache" or key=="sms" or key=="oppose" or key=="scan" or key=="real":
		enter(current)
	else:hud()

func available():
	return complete(["doc","phone","pc","guest"])

func second():
	return complete(["mail","cut","cache"])

func ready_board():
	return complete(["sms","paper","oppose"]) and (not has("scan") or has("real"))

func target():
	for pair in [["doc","核对桌上的死亡证明与删除委托"],["phone","检查手机里的旧站名表"],["pc","接入笔记本与云盘，试听家属附件"],["guest","和小满谈谈那段录音"]]:
		if not has(pair[0]):return pair[1]
	if current=="office":return "按 Q 切换沈砚，进入数据车厢"
	if not has("mail"):return "去车头对照两封邮件中的生成记录"
	if not has("cut"):return "查看工作群置顶的授权录音"
	if not has("cache"):return "到回收站核查音频长度"
	if current=="bus":
		if not has("rec"):return "按 Q 切到旧居，扫描康复机"
		if not has("review"):return "在回收站配对设备，重组原带"
		if not has("card"):return "在旧居调查冰箱贴，查明敲击含义"
		if not has("oppose"):return "在工作群对照原带，确认回答对象"
		if not has("sms"):return "查看站台通知，恢复撤回的私信"
		if has("scan") and not has("real"):return "前往末排书包，试听私人录音"
		if not has("paper"):return "回到旧居，查清康复计划的用途"
	else:
		if not has("rec"):return "靠近康复机，扫描背面编号"
		if not has("card"):return "检查冰箱上的沟通卡"
		if not has("woman"):return "向小满出示生成记录，询问康复计划"
		if not has("paper"):return "检查康复机的包装，取出项目说明"
		if not has("sms"):return "按 Q 返回车厢，继续数据调查"
		if has("scan") and not has("real"):return "按 Q 进入车厢，检查末排书包"
	if not has("scan"):return "可去旧居检查黄书包，或按 B 推理"
	return "按 B 打开线索板，还原事件"

func enter(id):
	current=id
	g.room=id
	world.setup(id,g)
	hud()

func switch():
	if not available():message("请先完成事务所的四项调查。")
	elif current!="bus":enter("bus")
	elif second():enter("home")
	else:enter("office")

func examined(k):
	if k=="bag":return has("scan")
	if k=="cut" and has("review"):return has("oppose")
	if k=="cache" and has("rec"):return has("review")
	if k=="rec" and has("cold"):return has("paper")
	return has(k)

func hud():
	clear("walk",pause_menu)
	world.visible=true
	world.active=true
	save_game()
	var bus=current=="bus"
	gradient(0,0,1280,151,"04131bec","06171b00",true)
	gradient(0,553,1280,167,"05141900","051419f9",true)
	gradient(0,0,760,109,"03111adb","03111a00")
	rect(35,26,3,64,GOLD)
	txt({"office":"许照   /   事务所","home":"许照   /   林家旧居","bus":"沈砚   /   数据车厢"}[current],54,18,590,38,25,PAPER,1)
	txt("◇   "+target(),54,60,808,34,18,GOLD)
	if available():btn(("许照" if bus else "沈砚")+"   Q",843,29,114,42,switch,2,16)
	btn("线索板   B",969,29,130,42,board,1 if ready_board() else 0,16)
	btn("菜单   ESC",1110,29,133,42,pause_menu,3,16)
	for k in world.spots:
		var done=examined(k)
		var b=btn(("✓  " if done else "◇  ")+("房门" if k=="woman" and has("cold") else NAMES[k]),0,0,146 if k=="pc" else 116,35,world.go.bind(k),3 if done else 1,16)
		markers[k]=b
	if bus:
		var i=0
		var count=world.spots.size()
		for k in world.spots:
			btn(NAMES[k],640-count*73+i*146,591,136,38,world.go.bind(k),3 if examined(k) else 2,16)
			i+=1
		txt("点击站点自动走近    /    WASD 移动    ·    拖动鼠标转向    ·    E 调查",92,644,1096,37,16,DIM,0,1)
	else:
		txt("点击标记自动走近    /    WASD 移动    ·    E 调查    ·    B 案卷    ·    ESC 菜单",92,640,1096,41,17,PAPER,0,1)
	feedback=txt("",60,547,1160,37,18,GOLD,0,1)
	update_markers()

func update_markers():
	var taken=[]
	for k in markers:
		var b=markers[k]
		var point=world.spots[k][0]
		var cam=world.cam
		var p=cam.unproject_position(point)-b.size*.5
		b.visible=not cam.is_position_behind(point) and p.x>8 and p.x<1272-b.size.x and p.y>97 and p.y<545
		if b.visible:
			for r in taken:
				if Rect2(p,b.size).intersects(r):p.y=r.end.y+6
			b.position=p.round()
			taken.append(Rect2(b.position,b.size))

func _process(_dt):
	if screen=="walk":update_markers()
	update_audio()

func _unhandled_key_input(event):
	if frozen or test_mode or not event.pressed or event.echo:return
	match event.keycode:
		KEY_ESCAPE:
			if back.is_valid():back.call()
		KEY_ENTER,KEY_SPACE:
			if default_action.is_valid():default_action.call()
		KEY_B:
			if screen=="walk":board()
			elif screen=="board":hud()
		KEY_Q:
			if screen=="walk":switch()
		KEY_E:
			if screen=="walk":
				var k=world.nearest()
				if k!="":inspect(k)
				else: message("走近一个标记，或直接点击它。")

func pause_menu():
	panel("pause","雨还没停","暂停调查   /   进度已自动保存",hud)
	pic(3,66,169,669,379)
	txt(target(),68,558,734,52,20,GOLD)
	for i in range(4):
		btn(["继续调查","声音与操作","回到标题","退出游戏"][i],795,189+i*86,389,64,[hud,settings.bind(pause_menu),title,close_game][i],1 if i==0 else 0)

func sound_settings():
	AudioServer.set_bus_mute(0,quiet)
	music.stream_paused=not song_on

func toggle_audio(id,leave):
	if id==0:quiet=not quiet
	else:song_on=not song_on
	sound_settings()
	store_file()
	settings(leave)

func settings(leave):
	panel("settings","声音与操作","17 路   /   乘车须知",leave)
	btn("全部声音     "+("关" if quiet else "开"),75,182,260,56,toggle_audio.bind(0,leave),2)
	btn("背景音乐     "+("开" if song_on else "关"),351,182,260,56,toggle_audio.bind(1,leave),2)
	txt("W A S D　　移动　　／　　按住鼠标拖动或用左右键转动车厢视角\n\nE　　调查最近的物件，也可以直接点击物件标签或车内站点\n\nQ　　切换调查员　　　 B　　打开线索板　　　 Esc　　返回或暂停\n\n空格或回车　　继续单选对白　　　点击波形　　跳转到对应时间\n\n所有关键声音均有文字提示。完成每项调查后自动存档，结案后可回到抉择前。",76,264,1125,366,21)

func info(head,body,art=0,leave=hud):
	card("调查笔记",head,body,art,[["知道了",leave]],"",leave)

func inspect(k):
	match k:
		"doc":
			if has("doc"): info("林素琴的委托",JOURNAL.doc+"\n\n仅可处理已接入设备及云端托管资料。车载机已下载的报站包需运营方另行停用。",2)
			else: records()
		"phone":
			if not has("doc"):return info("未签收的手机","先核对委托档案，确认死亡证明与遗物清单。")
			collect(k,"旧站名表","母亲手机里的线路表上，这一站还叫造船厂。\n\n小满发来的站牌照片上写着「白鹭桥，6 月 18 日启用」。语音备忘录里，雨刷刮过玻璃。",-1,"bridge","签收手机与车内实录")
		"pc":
			if not has("doc"):return info("等待核验","先核对删除委托，才能接入云盘。")
			collect(k,"小满站.wav","寄件人　回声配音 · 客户服务\n附件　　家属纪念试听\n\n「林女士，您申请的试听已送达。我们会保留她每一个熟悉的停顿。」",3,"demo","签收电脑与云盘授权卡")
		"guest":
			if not complete(["pc","phone"]):return info("纸箱还在滴水","小满把手伸到暖气片旁，又缩了回来。\n\n「你先听听手机和电脑里的声音。两段都听过，就明白我为什么来找你们了。」")
			if has("guest"):return info("小满的请求",JOURNAL.guest)
			card("家属问询","「这真的是她吗？」","小时候我常坐在末排睡着。她下班回来，会凑到我耳边，偷偷给我报一站。\n\n她给全城的人报了二十年的站。我想找一句，只报给我听的。",0,[["我会查清楚。",promise.bind(true)],["找到也未必能给你。",promise.bind(false)]],"demo")
		"mail":
			if has(k):return collect(k,"同一批次 · R-0617",JOURNAL.mail,3,"demo")
			compare()
		"cut":
			if has("review") and not has("oppose"):return cross()
			collect(k,"置顶文件 · 授权凭证","周原　「按要求剪好了，这版只留 11 秒。」\n主管　「挂在后台，遇到投诉就发这份。」\n\n窗外的洒水车音乐，在问句结束时忽然断了一拍。",3,"cut","保存剪辑版")
		"cache":
			if not complete(["mail","cut"]):return info("回收站","需要从车头邮件和工作群取得批次、文件名，才能检索已删除的缓存。",3)
			if not has("cache"):return collect(k,"少了三十六秒","康复回访　06.03　源文件 00:47\n公司留档　06.04　已剪辑 00:11\n\n沈砚　「许照，去她家看看。床边的康复机应该还能读出原始编号。」",3,"","把缺口发给许照，解锁旧居")
			if not has("rec"):return info("需要设备编号","按 Q 切换到许照，调查林家旧居里的康复机。",3)
			if not has("paired"):return pairing()
			if not has("review"):
				order=[]
				return splice()
			recovered()
		"rec":
			if has("cold") and has("rec"):return collect("paper","包装盒的夹层","许照沿着纸盒接缝抽出一张发黄的说明书。\n\n「样本仅用于康复师评估发音改善情况。」\n背面印着对应的设备编号 H-17。",2)
			collect(k,"康复机 · H-17","背面配对标记　△　○　＝\n\n6 月 2 日　练习记录已上传至回声配音。\n小满曾在这台机器上登录。谁允许公司拿走这些声音？",2,"","扫描并发送编号")
		"card":
			collect(k,"一颗点和两颗点","冰箱上的卡片画着两行圆点。\n●　好　　　　● ●　不要\n\n许照　「要休息一会儿吗？」\n小满笑了笑，在桌上敲两下，低头继续收拾。",2,"knock","记录沟通方式和演示证词")
		"marks":
			collect(k,"木桌上的浅痕","桌沿并排两个指节印，木头磨得发白。试着轻轻叩下去，声音很闷。\n\n窗外开过一辆洒水车。许照突然想起了那份 11 秒的授权录音。",2,"knock")
		"photo":
			collect(k,"坐过了三站","照片里的小满抱着一只黄书包。母亲在照片背面写下了一行小字。\n\n「坐过了三站，她还舍不得叫醒我。」\n\n最后的「我」字被描过好多遍。",1)
		"woman":
			if has("cold"):return info("紧闭的房门","小满进了里屋。康复机的包装里应该还有一份项目说明。")
			if has(k):return info("小满的证词",JOURNAL.woman+"\n\n"+JOURNAL.paper)
			if not has("card"):return info("收拾到一半的房间","「我妈说不出话的时候，我怕自己猜错了她的意思。你看看冰箱上那张卡片。」")
			card("出示合成记录","「是我替她点的。」","我只想换一台免费的康复机。那时候她刚出院，一节课的钱，够我们吃一个星期。\n\n屏幕上写着「参与语音改善计划」。我以为，这样她就能早点说话。",0,[["当时的说明还在吗？",ask.bind(false)],["你怎么能替她答应？",ask.bind(true)]])
		"bag":
			if not has("sms"):return info("旧书包","拉链上还挂着一枚玩具车铃。没有设备清单，我还不能翻看她的私人物品。",1)
			var clue="我认出来了，和那张照片上一模一样。" if has("photo") else "和周原发来的设备照片一样，挂着车铃。"
			collect("scan","夹层中的录音笔",clue+"\n\n本地文件　末班车练习 · 06.08\n未同步。接入后须在数据车厢末排核对内容。",1,"","扫描录音笔")
		"sms":
			if not has("sms"):return restore_msg()
			restored()
		"real":
			if has("real"):return collect(k,"小满站 · 原声",JOURNAL.real,2,"real")
			card("末班车练习 · 06.08","波形尽头的呼吸","一段失败的发音。沈砚等了几秒，本想摘下耳机，忽然听见一声很轻的吸气。\n\n录音笔时间码连续，没有拼接。",2,[["核对最后一句",reveal],["跳到下一处人声",play.bind("real",5)]],"real")

func records():
	panel("records","核验委托人的身份","许照   /   遗物签收台",hud)
	rect(66,167,528,403,"e9debf")
	txt("死亡证明   /   017",98,192,456,60,31,INK,1)
	txt("姓名　　林素琴\n职业　　公交报站员\n日期　　6 月 12 日\n原因　　因病离世\n\n托管编号　 LS – 0719",98,264,440,266,23,"38352d")
	txt("签名委托   /   6 月 10 日",659,177,520,52,26,GOLD,1)
	txt("请销毁我中风以后所有的练声录音，包括副本。\n一段也别留给小满。\n\n仅可处理接入的遗物与托管声库。已导出的车载包，须由运营方另行停用。",660,235,511,217,20)
	txt("选择匹配的托管记录",660,462,501,41,17,TEAL)
	for i in range(3):
		var ids=["0716","0719","0791"]
		btn("LS – "+ids[i],660+177*i,517,160,52,found.bind("doc") if i==1 else message.bind("编号不符。请对照死亡证明下方的托管编号。"))

func promise(choice):
	g.promise=choice
	g.guest=true
	enter("bus")

func ask(cold):
	g.cold=cold
	g.woman=true
	if not cold:g.paper=true
	enter("home")
	if cold:info("门轻轻合上了","小满走进里屋。装康复机的纸箱还摆在桌边，也许里面有项目说明。")
	else:info("一张折过三次的纸","小满找出了当时随设备寄来的说明。\n\n「样本仅用于康复师评估发音改善情况。」\n\n她用指甲压平折痕。「我当时每个字都读了。」")

func compare():
	panel("compare","哪一份和《小满站》来自同一批次？","车头邮箱    /    比对生成记录",hud)
	txt("家属试听     /     小满站.wav",68,166,635,55,28,PAPER,1)
	txt("生成记录   R-0617    ·    06.17    ·    回声合成",68,228,577,40,19,TEAL)
	player("demo",68,296,551)
	txt("林素琴于 6 月 12 日去世。\n选择右侧的记录配对，试听声音和核对来源。",70,415,546,116,20)
	for i in range(3):
		btn(["造船厂旧版     /     T-0317    ·    03.17","康复练习        /     H-0617    ·    06.02","白鹭桥试播     /     R-0617    ·    06.17"][i],672,184+i*111,520,85,match_mail.bind(i),0,19)

func match_mail(i):
	if i!=2:return message("日期或批次对不上。留意编号的首字母。")
	collect("mail","她走后的第五天","《白鹭桥》和《小满站》均生成于 6 月 17 日。这两段都是合成的。\n\n沈砚　「但这不能证明，她生前没说过。」",-1,"bridge")

func pairing():
	panel("pair","匹配康复机的配对标记","云盘备份   /   账户授权有效",hud)
	pic(2,68,175,568,320)
	txt("许照的扫描记录     H-17    /    △    ○    ＝",68,513,555,65,22,TEAL)
	for i in range(3):
		btn(["H-71       ○   △   ＝","H-17       △   ○   ＝","H-17       △   ＝   ○"][i],699,191+i*112,465,82,unlock.bind(i),0,24)

func unlock(i):
	if i!=1:return message("图形顺序或设备编号不一致。")
	g.paired=true
	save_game()
	order=[]
	splice()

func splice():
	panel("splice","恢复回访原带","回收站   /   点选片段排序，按设备计时和背景音乐衔接",hud)
	var desc=["08:12:00    /    15 秒\n音乐渐近 · 同意","08:12:15    /    15 秒\n音乐最响 · 报新站","08:12:30    /    17 秒\n音乐远去 · 两声闷响"]
	for i in range(3):
		var k=[2,0,1][i]
		var x=68+389*i
		btn("片段  "+"CAB"[i]+"       "+("已选" if k in order else "＋"),x,169,360,49,add_clip.bind(k),2 if k in order else 0)
		txt(desc[k],x+17,229,331,84,20)
		btn("试听片段",x,326,360,42,play.bind("clip"+str(k)),3,16)
		var label="空位  %02d"%(i+1)
		if i<order.size():label="片段  "+"ABC"[order[i]]
		btn(label,x,444,360,75,remove_clip.bind(i),1 if i<order.size() else 3,23)
	txt("按先后顺序放入三个片段。点击下方片段可撤回。",68,543,1078,47,18,DIM)
	btn("拼接并校验    →",913,621,297,55,join_clips,1)

func add_clip(k):
	if not k in order:order.append(k)
	splice()
	play("clip"+str(k))
func remove_clip(i):
	if i<order.size():order.remove_at(i)
	splice()
func join_clips():
	if order!=[0,1,2]:return message("时间码不连续。请先撤下错位片段，从 08:12:00 开始。")
	g.review=true
	save_game()
	recovered()

func recovered():
	card("云端原始回访   /   00:47","两个问题","00:02　同意把练习发给康复师吗？\n00:11　「同意。」\n00:20　用您的声音替您报新站，可以吗？\n00:33　咚。咚。\n\n打开工作群，把原带与 11 秒的文件对照。",3,[["返回车厢",hud],["跳至两下敲击",play.bind("review",32)]],"review")

func cross():
	if not has("card"):return info("仍然无法辨认的声响","许照需要在林家找到母女平时怎样沟通的证据。",3)
	panel("cross","「同意」原本回答的是哪一问？","工作群   /   原带与授权文件对照",hud)
	txt("原始回访   47 秒",70,161,580,45,22,TEAL)
	player("review",67,220,554,false)
	txt("00:02　把练习发给康复师？ → 同意\n00:20　用声音报新站？ → 两下敲击",70,328,563,100,20)
	txt("授权成品   11 秒",666,161,518,45,22,GOLD)
	btn("试听 11 秒成品",666,221,535,71,play_cut,2)
	txt("把声音用来报新站？ → 同意\n沟通卡和证词　　一下是好，两下是不要。",666,328,546,100,20)
	for i in range(3):
		btn(["同意报新站","仅同意交给康复师","两件事都同意"][i],69+386*i,487,364,70,answer.bind(i))

func play_cut():
	card("公司成品","11 秒授权凭证","「那我们用您的声音，以后替您报新站，可以吗？」\n\n「同意。」",3,[["回到对照",cross]],"cut",cross)

func answer(i):
	if i!=1:return message("留意第一问后的时间码，以及她敲了几下桌子。")
	collect("oppose","被剪掉的拒绝","他们把第二个问题接到了第一句「同意」前面。\n\n许照　「她已经回答过了。她说，不要。」\n\n车门解锁。门外有一条撤回的消息。",2,"knock","确认矛盾，打开站台")

func restore_msg():
	panel("msg","一条已撤回的消息","站台   /   查找手机本地通知",hud)
	txt("周原　 06.09   21:14\n\n「原带放回去了。明早……」\n\n通知正文已从会话移除。选择匹配的系统快照。",70,187,551,293,22)
	for i in range(3):
		btn(["06.09   20:14    录音上传成功","06.09   21:14    周原发来一条消息","06.10   21:14    账户登录提醒"][i],650,200+105*i,544,70,restored if i==1 else message.bind("时间对不上，请核对日期和分钟。"))

func restored():
	collect("sms","周原 · 求助","「是我剪的。原带放回去了。更新推到 20 号早上六点了，请帮我叫停，别把工号给公司。」\n\n下发单证实了时间。附件里还有一张设备清单，黄书包旁的旧录音笔标着「未同步」。\n\n你可以先去旧居找它，也可以直接推理。",3,"","保存私信和下发单")
func reveal():
	card("私人练习   /   06.08","「下一站……小满。」","「带好你的……小书包。」\n\n这是她亲口说的。这段录音也属于她要求销毁的练习。沈砚摘下一边耳机。\n\n许照　「找到了吗？」",1,[["找到了。",reveal_answer.bind(true)],["先别叫她进来。",reveal_answer.bind(false)]],"real")
func reveal_answer(v):
	g.told=v
	found("real")

const STOPS=["康复室","回访日","剪辑室","白鹭桥","小满站"]
const QUESTIONS=["样本最初被允许送往哪里？","她用什么方式回答了第二问？","谁把不相干的问答接在了一起？","如何确认新站已使用合成声音？","最后的私人留言是否属于委托范围？"]
const PROOFS=["车内实录与生成记录","47 秒原带与沟通卡","纸质说明与同步记录","原声录音与删除委托","剪辑成品与周原私信"]
const SOLUTIONS=[2,1,4,0,3]
const FINDINGS=["她只许可康复师评估，却有样本流入配音公司。","第二问之后响了两下。她拒绝了合成报站。","剪辑师周原移接问答，随后私下求助。","更名当晚的车内实录与合成试播相符。","她真的为女儿报过站，也要求将它删除。"]
const EVIDENCE=["11 秒成品","47 秒原带","周原私信","合成试听","私人原声"]
const LABELS=["隐私","证据","求救","误导"]

func board():
	panel("board","把站牌接回她的人生","案件 017    /    线索板",hud)
	btn("查阅案卷",902,53,158,42,journal.bind(0),2,16)
	if not ready_board():
		txt("调查尚未完成",68,160,760,59,28,GOLD,1)
		txt(target(),68,234,1090,58,24)
		var i=0
		for k in ["doc","phone","pc","guest","mail","cut","cache","rec","card","paper","review","oppose","sms","real"]:
			btn(("✓   " if has(k) else "◇   ")+["核验委托","签收手机","接入云盘","询问家属","生成记录","授权成品","缺失索引","设备扫描","沟通卡","项目说明","恢复原带","交叉验证","周原私信","私人原声（可选）"][i],68+(i%4)*289,326+(i/4)*65,275,50,journal.bind(0) if has(k) else hud,2 if has(k) else 3,16)
			i+=1
		btn("继续调查   →",954,607,252,54,hud,1)
		return
	var count=5 if has("real") else 4
	var idx=g.links.size()
	rect(139,205,982,2,"385e66")
	for i in range(5):
		var c=GOLD if i<idx else (TEAL if i==idx and i<count else DIM)
		txt("0"+str(i+1),92+228*i,146,161,37,16,c,2,1)
		rect(163+228*i,196,18,18,c if i<=idx and i<count else "385e66")
		txt(STOPS[i] if i<count else "未接入",85+228*i,228,174,42,21,c,1,1)
	if idx<count:
		txt(QUESTIONS[idx],68,302,1140,53,29,PAPER,1)
		txt("为第 %d 站选出能相互印证的材料。"%(idx+1),69,359,1000,35,18,DIM)
		for i in range(5):
			var used=i in g.links
			if i==3 and not has("real"):continue
			btn(("已连接   " if used else "")+PROOFS[i],68+i%3*386,421+i/3*77,362,61,link.bind(i),3 if used else 0,18)
		if idx>0:feedback.text=FINDINGS[idx-1]
	else:
		for i in range(count):
			txt("0%d    %s      %s"%[i+1,STOPS[i],FINDINGS[i]],73,291+i*56,1122,49,21)
		feedback.text="小满站未接入。仍可返回旧居继续调查。" if count==4 else "五站已接通。她的声音留在了终点。"
		btn("标记材料   →",927,618,285,54,tags,1)

func link(i):
	var idx=g.links.size()
	if i!=SOLUTIONS[idx]:
		return message(["查查上传时的项目说明。","两次敲击是关键。","谁承认自己动了剪刀？","需要对照昨晚的车内声音。","对照她的签名委托。"][idx])
	g.links.append(i)
	save_game()
	tone("found")
	board()

func journal(index):
	panel("journal","案卷记录","调查记录    /    %02d"%JOURNAL.size(),board)
	var keys=[]
	for k in JOURNAL:
		if has(k):keys.append(k)
	if keys.is_empty():txt("还没有收入材料。先核对桌上的委托档案。",68,198,1111,57,23)
	for i in range(index,mini(index+7,keys.size())):
		var y=161+62*(i-index)
		txt("%02d"%(i+1),70,y,60,48,16,TEAL,2)
		txt(JOURNAL[keys[i]],133,y,997,49,18)
		var audio={"review":"review","real":"real","phone":"bridge","card":"knock","cut":"cut","pc":"demo"}
		if keys[i] in audio:btn("试听",1133,y,74,39,play.bind(audio[keys[i]]),2,15)
		rect(66,y+53,1145,1,"24424c")
	if index>0:btn("上一页",904,622,144,48,journal.bind(index-7))
	if index+7<keys.size():btn("下一页",1061,622,144,48,journal.bind(index+7))

func tags():
	panel("tags","这份材料，对你意味着什么？","线索分类    /    每行至少一项，可多选，无道德评分",board)
	for i in range(5 if has("real") else 4):
		var y=170+i*82
		txt(EVIDENCE[i],82,y,244,56,23,PAPER,1)
		for j in range(4):
			var key=str(i)+str(j)
			btn(LABELS[j],356+j*217,y,195,54,tag.bind(key),1 if g.tags.has(key) else 0)
	feedback.text="你做的标记将随回执存档。"
	btn("返回事务所   →",916,616,298,55,deliberate,1)

func tag(k):
	if k in g.tags:g.tags.erase(k)
	else:g.tags[k]=true
	save_game()
	tags()

func deliberate():
	for i in range(5 if has("real") else 4):
		var done=false
		for j in range(4):
			if g.tags.has(str(i)+str(j)):done=true
		if not done:return message("尚未标记「"+EVIDENCE[i]+"」。")
	mode=0
	erased=[]
	save_game()
	var body="许照　「要是删掉，就只剩那个说得特别像她的了。」" if has("real") else "许照　「还有一支录音笔留在林家。现在结案，我们就再也不知道里面有什么了。」"
	card("事务所   /   05:43","小满还在玻璃外等着",body+"\n\n沈砚　「她留给我们的最后一句话，也写得很清楚。」",3,[["打开删除终端",terminal],["再调查一会儿",hud]],"",tags)

func select_mode(i):
	mode=i
	terminal()
func toggle_group(i):
	if i in erased:erased.erase(i)
	else:erased.append(i)
	terminal()

func total():return 5 if has("real") else 4

func disposition(i):
	match mode:
		0:return "销毁"
		1:return "保留"
		2:return "销毁" if i in erased else "保留"
		3:return "离线封存"
		4:return ["交小满","脱敏移交","销毁","仅交试听","交小满"][i]
		5:return ["销毁","交警方","交警方","销毁","销毁"][i]
		_:return ["销毁","公开对照","匿名节选","销毁","销毁"][i]

func summary():
	match mode:
		0:return "所有已接入资料将消失。周原失去原带佐证。"
		1:return "原账户保持同步。明早的声包会继续生成，事务所将收到质询。"
		2:return "逐项点击右侧材料切换保留和销毁。保留练声或私人原声会违背委托。"
		3:return "暂停同步。需两人共同开封，委托暂缓执行。"
		4:return "由小满掌管资料。抹去周原身份，销毁声库，清空事务所副本。"
		5:return "提交原带和未匿名私信，周原身份进入调查记录。清空本地副本。"
		_:return "公布剪辑对照、下发单和匿名求助节选。周原仍可能被认出。清空本地副本。"

func terminal():
	panel("terminal","删除终端","处置预览    /    选择一项方案，核对每份材料的去向",tags)
	for i in range(7):
		btn("%02d      %s"%[i+1,MODES[i]],68,156+i*63,271,52,select_mode.bind(i),1 if mode==i else 0,18)
	for i in range(total()):
		var y=157+i*56
		txt(GROUPS[i],397,y,452,48,19)
		if i in [1,3,4]:
			btn("试听",884,y+5,83,37,play.bind({1:"review",3:"demo",4:"real"}[i]),3,15)
		var t=disposition(i)
		if mode==2:btn("切换  /  "+t,986,y,215,46,toggle_group.bind(i),4 if t=="销毁" else 2,17)
		else:txt(t,981,y,217,44,18,"f89372" if t=="销毁" else TEAL,0,2)
		rect(393,y+49,810,1,"29454e")
	txt(summary(),395,447,813,76,20,GOLD)
	txt("已下载的车载包须另行停用。"+("所有设备均已核对。" if has("real") else "林家还有一支未接入的录音笔，本次不会处理。"),395,526,805,65,17,DIM)
	btn("返回调查",719,620,184,53,hud)
	btn("核对处置单    →",921,620,286,53,confirm_plan,1)

func confirm_plan():
	if mode==2 and (erased.is_empty() or erased.size()==total()):
		return message("部分删除至少要销毁一项、保留一项。")
	var lines=""
	for i in range(total()):lines+=GROUPS[i]+"   →   "+disposition(i)+"\n"
	if not has("real"):lines+="\n未核对的旧录音笔将留在林家。"
	card("处置单   /   二次确认","确认"+MODES[mode].replace("　","")+"？",lines,3,[["确认执行，在回执簿留档",execute],["返回修改",terminal]],"",terminal)

func consequences():
	var raw=disposition(0)=="保留" or (has("real") and disposition(4)=="保留")
	var request="已履行" if has("real") else "仅处理已接入资料"
	if raw or mode==4:request="未履行"
	if mode==3:request="暂缓执行"
	var active=disposition(3)=="保留"
	var who=["无人","事务所","事务所" if not 4 in erased else "无人","封存柜","小满","无人","无人"][mode] if has("real") else "未核对"
	var trust=int(has("promise"))+int(not has("cold"))+int(has("told") and mode==4)
	var result={"mode":mode,"erased":erased.duplicate() if mode==2 else [],"original":who,"request":request,"synthesis":active,"witness":disposition(2),"proof":disposition(1),"trust":trust,"complaint":mode in [1,6] or (mode==2 and raw),"tags":g.tags.duplicate(),"groups":[]}
	for i in range(total()):result.groups.append(disposition(i))
	return result

func execute():
	var result=consequences()
	var existed=false
	for i in range(history.size()):
		if int(history[i].mode)==mode:
			history[i]=result
			existed=true
	if not existed:history.append(result)
	save_game()
	aftermath(result)

func aftermath(result):
	clear("ending")
	world.setup("bus",g,mode,erased)
	world.visible=true
	gradient(0,243,1280,477,"04101800","040f17ff",true)
	rect(0,0,1280,76,"081821bc")
	txt("回执   %02d / 07      ·      %s"%[mode+1,MODES[mode]],66,14,755,48,19,TEAL)
	txt(ENDINGS[mode],67,382,1084,80,47,PAPER,1)
	var endings=[
	"最后一盏灯熄灭了。街上，早班车还是用她的声音报了白鹭桥。\n次日，周原的账号变成了灰色。谁也拿不出被剪掉的那句话。",
	"两列光影并排驶过，一前一后，报出同一个站名。\n次日，新的声包如期下发。事务所收到第一封逾期质询。",
	("声库还在，小满站依然流畅得没有一丝停顿。" if result.synthesis else "车厢空了几排。六点，合成任务停在了零。")+"\n次日，"+("周原约你带原带去见他。" if result.proof=="保留" else "周原问你还有没有证据。你没有回复。"),
	"车门落锁，玻璃里只剩下两个人的倒影。\n次日，许照来问另一把钥匙在哪里。沈砚把手插回口袋。",
	("小满听完，轻轻敲了两下桌面。许照没有再按播放键。" if has("real") else "小满看着「合成试听」四个字，合上了电脑。旧录音笔还在林家。")+"\n次日，"+("她发来一张母亲的旧照，说下次可以再聊聊。" if result.trust>=2 else "她取走纸箱，没留下新的联系方式。"),
	"警员拍下站牌的编号。小满等到天亮，也没有等到那句报站。\n次日，运营方暂停更新。受理回执里留着周原的真名。",
	"车窗涌进无数屏幕的反光。那句「同意」被剪成了循环短视频。\n次日，争议报站被撤下。事务所收到投诉，门口却排满了别的家庭。"]
	txt(endings[mode],70,467,1142,98,21)
	txt("委托　"+result.request+"      /      私人原声　"+result.original+"      /      声库　"+("可生成" if result.synthesis else ("暂停" if mode==3 else "停用")),71,595,866,56,17,GOLD)
	default_action=hook
	btn("查看旧档案   →",957,598,248,54,hook,1)
	var sound=["bridge","demo","demo" if result.synthesis else "bell","knock","real" if has("real") else "demo","safe","yes"][mode]
	play(sound,5 if sound=="real" else 0)
	if sound=="real" and mode==4:after_taps()

func after_taps():
	await get_tree().create_timer(11.1).timeout
	if screen=="ending" and mode==4:tone("knock")

func hook():
	card("独立纸档   /   与本案公司前身匹配","多出来的一张回执","打印机又响了一次。沈砚把七岁时的回执贴上去，被墨水涂黑的地方，编号严丝合缝。\n\n儿童声样本　000　　　沈砚　七岁\n删除执行人　许敬川　　许照之父\n执行状态　　已删除　　交付副本　1",3,[["抬起头   →",credits]],"bell",credits)
func credits():
	clear("credits",title)
	pic(3)
	gradient(0,60,1280,660,"03141922","03141aff",true)
	txt("「许照，你爸当年把那一份给谁了？」",60,336,1160,87,38,PAPER,1,1)
	txt("第 一 章      到 站 叫 我     /     完",60,458,1160,58,23,GOLD,1,1)
	btn("回到处置前",339,588,186,52,revisit,0)
	btn("查看回执簿",545,588,186,52,archive,2)
	btn("回到标题",751,588,186,52,title,1)

func revisit():
	world.setup(current,g)
	terminal()

func archive():
	panel("archive","回执簿　 %d / 7"%history.size(),"按方案保留最近一次回执    /    可继续调查尝试其他结局",title)
	for i in range(7):
		var r=null
		for rec in history:
			if int(rec.mode)==i:r=rec
		var y=161+71*i
		txt("%02d"%(i+1),70,y,74,54,19,TEAL,2)
		txt(ENDINGS[i] if r else "尚未解锁",147,y,295,54,23,PAPER if r else DIM,1)
		if r:txt(MODES[i]+"     /     "+r.request+"     /     私人原声　"+r.original+"     /     证据　"+r.proof,436,y,777,54,17,GOLD)
		rect(67,y+59,1141,1,"203c46")

func verify():
	await preload("res://scripts/verification.gd").new().run(self)
