extends RefCounted
var game
var pictures=false
var seen={}
var failures=0

func check(v,msg):
	if not v:
		failures+=1
		print("FAIL ",msg)

func snap(id):
	if not pictures or id in seen:
		await game.get_tree().process_frame
		return
	seen[id]=true
	for i in range(3):await game.get_tree().process_frame
	RenderingServer.force_draw(false)
	game.get_viewport().get_texture().get_image().save_png("/private/tmp/game3-test/"+id+".png")

func press(part):
	for n in game.ui.get_children():
		if n is Button and part in n.text:
			n.pressed.emit()
			return
	check(false,"Missing button "+part+" at "+game.screen)

func walk(k):
	game.world.go(k)
	for j in range(80):
		if game.screen!="walk":break
		game.world._process(.04)
	check(game.screen!="walk","did not reach "+k)

func run(root):
	game=root
	pictures="--gallery" in OS.get_cmdline_user_args()
	await snap("title")
	for deep in [true,false]:
		game.start()
		for j in range(4):game.default_action.call()
		await snap("office")
		walk("doc")
		await snap("records")
		press("0716")
		check(game.screen=="records","wrong id accepted")
		press("0719")
		for k in ["phone","pc"]:
			walk(k)
			await snap(k)
			game.default_action.call()
		walk("guest")
		press("我会" if deep else "未必")
		await snap("bus")
		walk("mail")
		game.match_mail(0)
		press("白鹭桥")
		game.default_action.call()
		walk("cut")
		game.default_action.call()
		walk("cache")
		game.default_action.call()
		game.switch()
		await snap("home")
		for k in ["photo","marks","rec","card"]:
			walk(k)
			await snap(k)
			game.default_action.call()
		walk("woman")
		press("说明还" if deep else "替她")
		game.default_action.call()
		if not deep:
			check(not game.has("paper"),"shortcut paper")
			walk("rec")
			game.default_action.call()
		game.switch()
		walk("cache")
		game.unlock(0)
		game.unlock(1)
		await snap("splice")
		game.add_clip(2)
		game.join_clips()
		check(not game.has("review"),"accepted incomplete audio")
		game.remove_clip(0)
		for j in range(3):game.add_clip(j)
		press("拼接")
		await snap("review")
		press("返回车厢")
		game.title()
		game.checkpoint=JSON.parse_string(FileAccess.get_file_as_string(game.path)).save
		game.resume_game()
		check(game.has("review"),"resume lost raw audio")
		walk("cut")
		await snap("cross")
		game.answer(2)
		game.answer(1)
		game.default_action.call()
		walk("sms")
		press("周原发来")
		game.default_action.call()
		check(game.ready_board(),"board unavailable")
		if deep:
			game.switch()
			walk("bag")
			game.default_action.call()
			check(not game.ready_board(),"unverified pen bypass")
			game.switch()
			walk("real")
			press("核对最后")
			press("找到了")
		game.board()
		await snap("board")
		game.link(1)
		check(game.g.links.is_empty(),"incorrect evidence accepted")
		for i in range(game.total()):game.link(game.SOLUTIONS[i])
		press("标记材料")
		game.deliberate()
		check(game.screen=="tags","no tags accepted")
		for i in range(game.total()):game.tag(str(i)+str(i%4))
		game.deliberate()
		press("打开删除")
		await snap("terminal")
		for i in range(7):
			game.select_mode(i)
			if i==2:
				game.confirm_plan()
				check(game.screen=="terminal","partial delete with no selection")
				game.toggle_group(0)
				game.toggle_group(3)
			game.confirm_plan()
			var result=game.consequences()
			if i==0:check(result.request==("已履行" if deep else "仅处理已接入资料"),"incorrect contract status")
			if i==4:check(result.original==("小满" if deep else "未核对"),"invented audio")
			press("确认执行")
			check(game.screen=="ending","ending missing")
			await snap("ending"+str(i))
			press("查看旧档案")
			await snap("hook")
			press("抬起头")
			press("回到处置前")
		game.archive()
		await snap("archive")
		check(game.history.size()==7,"ending count")
		print("Route deep=",deep," completed, receipts: ",game.history.size())
	print("VERIFY failures=",failures)
	await game.close_game(failures)
