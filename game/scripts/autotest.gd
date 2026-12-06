extends Node
## Debug only: `Godot --path . -- --test=<dir>` plays a scripted session and saves screenshots, then quits.

var game
var dir := ""
var t := 0.0
var step := 0
var plan := [
	[2.5, "shot", "menu"], [0.1, "face", ""], [0.5, "shot", "face"], [0.1, "blinkshut", ""], [0.3, "shot", "face_shut"], [0.1, "unhold", ""], [0.1, "back", ""], [0.5, "shot", "back"], [0.1, "unlock", ""], [0.1, "shop", ""], [3.5, "shot", "shop"], [0.1, "tab_hat", ""], [0.6, "shot", "shop_hat"], [0.1, "try_mantle", ""], [0.1, "spin", ""], [1.5, "shot", "shop_mantle"], [0.1, "tab_hands", ""], [0.1, "zoom", ""], [1.0, "shot", "shop_hands"], [0.1, "menu", ""], [1.0, "shot", "menu2"], [0.1, "ach", ""], [0.9, "shot", "ach_toast"], [0.1, "achscreen", ""], [0.8, "shot", "ach_screen"], [0.2, "howto", ""], [1.0, "shot", "howto"],
	[0.1, "menu", ""], [0.2, "play", ""], [0.3, "lineup", ""], [0.6, "shot", "mice_front"], [0.1, "lineup_back", ""], [0.5, "shot", "mice_back"], [0.1, "unlock", ""], [5.0, "shot", "play_start"], [0.1, "bot", ""], [5.0, "shot", "play_run"],
	[0.1, "crouch", ""], [1.0, "shot", "crouch"], [0.1, "scoop", ""], [0.5, "scoopcam", ""], [0.25, "shot", "scoop1"], [0.12, "shot", "scoop2"], [0.1, "unlock", ""], [0.1, "build", ""], [0.2, "camside", ""], [0.1, "wallcam", ""], [1.0, "shot", "build_mid"], [2.4, "shot", "build_done"], [0.1, "unlock", ""], [0.1, "bot", ""],
	[8.0, "shot", "play_later"], [10.0, "shot", "play_later2"], [0.1, "over", ""], [3.0, "shot", "over"], [0.1, "quit", ""],
]


const UI_PLAN := [
	[2.5, "shot", "u_menu"], [0.1, "hoverplay", ""], [0.8, "shot", "u_salute"], [0.1, "coins", ""], [0.1, "shop", ""], [3.0, "shot", "u_deals"],
	[0.1, "seltab", "sets"], [1.2, "shot", "u_sets"], [0.1, "action", ""], [0.6, "shot", "u_confirm"], [0.1, "yes", ""], [0.4, "shot", "u_bought"],
	[0.1, "seltab", "chests"], [0.6, "shot", "u_chests"], [0.1, "action", ""], [0.4, "yes", ""], [0.5, "shot", "u_chest_shake"], [1.6, "shot", "u_chest_open"],
	[0.1, "close", ""], [0.1, "seltab", "deals"], [0.1, "pickdeal", ""], [0.5, "shot", "u_deal_sel"], [0.1, "seltab", "hat"], [0.5, "shot", "u_hat"],
	[0.1, "menu", ""], [0.3, "settings", ""], [1.8, "shot", "u_settings"], [0.1, "howto", ""], [1.8, "shot", "u_howto"], [0.1, "achscreen", ""], [1.8, "shot", "u_ach"],
	[0.1, "menu", ""], [1.8, "shot", "u_menu2"], [0.1, "play", ""], [1.5, "pausegame", ""], [1.0, "shot", "u_pause"], [0.1, "resumegame", ""], [0.3, "over", ""], [0.9, "shot", "u_over1"], [1.6, "shot", "u_over2"], [1.5, "shot", "u_over3"], [0.1, "quit", ""],
]


const STORY_PLAN := [
	[1.5, "god", ""], [0.1, "dlg", "1"], [0.1, "story", ""], [1.6, "shot", "s_title"], [3.0, "shot", "s_start"],
	[0.1, "tp", "-16,86.5,3.14"], [1.6, "shot", "s_amb1"], [1.4, "shot", "s_amb2"], [1.4, "shot", "s_amb3"], [20.0, "until", "amb"], [0.8, "shot", "s_ambfight"],
	[0.1, "aimat", ""], [0.5, "shot", "s_aim"], [0.1, "release", ""], [0.25, "shot", "s_throw"], [0.8, "killamb", ""], [0.6, "shot", "s_ambwin"], [20.0, "until", "reach"], [1.0, "shot", "s_trail"],
	[0.1, "tp", "-12,70,1.57"], [1.5, "shot", "s_street"], [0.1, "tp", "21.5,58.25,1.57"], [1.2, "shot", "s_door"],
	[0.1, "tp", "26.0,58.25,1.57"], [1.2, "shot", "s_house0"], [20.0, "until", "hearth"], [0.3, "shot", "s_frozen"], [0.1, "tp", "27.6,58.0,1.9"], [3.5, "shot", "s_hearth0"], [0.1, "forcee", ""], [0.9, "shot", "s_hearth1"], [20.0, "until", "house"], [0.1, "noe", ""], [1.0, "shot", "s_lit"], [1.0, "shot", "s_house1"], [2.5, "shot", "s_house2"], [3.0, "shot", "s_house3"], [3.5, "shot", "s_house4"],
	[4.0, "shot", "s_house5"], [4.0, "shot", "s_house6"], [4.0, "shot", "s_house7"], [20.0, "until", "to_square"], [0.5, "shot", "s_house8"], [0.1, "phase", ""],
	[0.1, "tp", "18,58,3.14"], [1.5, "shot", "s_bag"], [0.1, "tp", "16.5,46,4.71"], [1.4, "shot", "s_road1"], [1.6, "shot", "s_road2"], [20.0, "until", "amb"], [0.6, "shot", "s_road3"], [0.1, "killamb", ""],
	[20.0, "until", "to_square"], [1.2, "shot", "s_walk"], [0.1, "tp", "0,35,3.14"],
	[2.4, "shot", "s_arrive1"], [2.4, "shot", "s_arrive2"], [30.0, "until", "pick"], [1.0, "shot", "s_cards"], [20.0, "until", "battle"], [3.0, "shot", "s_battle"],
	[0.1, "abil", ""], [1.0, "shot", "s_ability"], [0.1, "aimat", ""], [0.4, "shot", "s_ability2"], [0.1, "release", ""], [0.3, "swing", ""], [0.15, "shot", "s_ability3"], [0.1, "abiloff", ""],
	[0.1, "phase", ""], [0.1, "killall", ""], [4.5, "shot", "s_wave2"], [0.1, "killall", ""], [4.5, "shot", "s_wave3"], [0.1, "killall", ""],
	[1.5, "shot", "s_bwin"], [3.0, "shot", "s_kingdown"], [2.5, "phase", ""], [2.0, "shot", "s_boss"], [2.0, "shot", "s_boss2"], [2.0, "shot", "s_boss3"],
	[0.1, "bosshp", "1"], [0.3, "hitboss", ""], [1.0, "shot", "s_won"], [4.0, "shot", "s_fin1"], [3.0, "shot", "s_fin2"], [2.5, "shot", "s_magic"], [2.0, "shot", "s_dissolve"],
	[3.0, "shot", "s_tree1"], [3.0, "shot", "s_tree2"], [2.5, "shot", "s_creator"], [3.0, "shot", "s_creator2"], [3.0, "shot", "s_gifts_pile"], [1.0, "shot", "s_ret0"], [1.0, "shot", "s_ret1"], [1.0, "shot", "s_return"], [0.1, "campos", ""],
	[2.0, "phase", ""], [0.1, "campos", ""], [6.0, "shot", "s_npcgifts"], [0.1, "campos", ""], [0.1, "give1", ""], [0.4, "shot", "s_give1"], [0.1, "giftall", ""], [2.6, "phase", ""], [3.0, "shot", "s_final1"], [3.5, "shot", "s_final2"], [3.0, "shot", "s_final3"],
	[9.0, "shot", "s_over"], [0.1, "quit", ""],
]


func _ready() -> void:
	if OS.get_cmdline_user_args().has("--ui"): plan = UI_PLAN
	if OS.get_cmdline_user_args().has("--story"): plan = STORY_PLAN
	if OS.get_cmdline_user_args().has("--font"): plan = [[1.5, "god", ""], [0.1, "dlg", "1"], [0.1, "story", ""], [6.0, "uit", "dlg"], [1.5, "uit", "dlg2"], [1.5, "uit", "hide"],
		[1.0, "uit", "big"], [2.0, "uit", "chap"], [4.0, "quit", ""]]
	if OS.get_cmdline_user_args().has("--trailer"):     # v42: clean cinematic frames for the pitch deck
		process_priority = 1000
		var extra := {
			"s_start": [["cine", "player,amb0,0.0,1.3,-3.2,A,1.1,50"], ["nohud", ""], [0.6, "shot", "c_start"]],
			"s_amb2": [["cine", "player,amb0,0.9,1.5,-2.6,B,0.9,48"], ["nohud", ""], [0.4, "shot", "c_amb"], ["cine", "amb0,player,-1.6,0.6,2.6,A,1.0,50"], [0.4, "shot", "c_amb_mouse"], ["cineoff", ""]],
			"s_house3": [["nohud", ""], [0.3, "shot", "c_house"]],
			"s_battle": [["nohud", ""], ["cine", "player,origin,0.9,1.6,-2.8,B,1.5,55"], [0.4, "shot", "c_battle"], ["cineoff", ""]],
			"s_boss": [["nohud", ""], ["cine", "player,boss,0.9,1.6,-2.8,B,2.4,45"], [0.3, "shot", "c_boss_over"], ["cine", "boss,player,-2.2,0.5,4.8,A,2.6,50"], [0.3, "shot", "c_boss_low"], ["cine", "player,boss,-4.0,2.6,-6.0,B,1.5,55"], [0.3, "shot", "c_boss_wide"], ["cineoff", ""]],
			"s_boss2": [["cine", "boss,player,2.2,0.8,5.5,A,2.4,48"], [0.3, "shot", "c_boss_low2"], ["cine", "player,boss,-1.0,1.4,-3.0,B,2.2,42"], [0.3, "shot", "c_boss_over2"], ["cineoff", ""]],
			"s_boss3": [["cine", "boss,player,0.0,1.0,7.0,A,2.2,45"], [0.3, "shot", "c_boss_front"], ["cineoff", ""]],
			"s_tree2": [["nohud", ""], ["cine", "origin,player,0.0,2.5,19.0,A,4.5,50"], [0.4, "shot", "c_tree_wide"], ["cineoff", ""]],
			"s_gifts_pile": [["cine", "origin,player,5.5,1.4,11.5,A,3.0,55"], [0.4, "shot", "c_gifts"], ["cineoff", ""]],
			"s_final2": [["nohud", ""], ["cine", "origin,player,0.0,3.0,21.0,A,5.0,50"], [0.4, "shot", "c_final_wide"], ["cine", "origin,player,-7.0,1.2,12.0,A,4.0,55"], [0.4, "shot", "c_final_side"], ["cineoff", ""]],
		}
		plan = []
		for st in STORY_PLAN:
			plan.append(st)
			if st[1] == "shot" and extra.has(st[2]):
				for e in extra[st[2]]:
					if e.size() == 2: plan.append([0.05, e[0], e[1]])
					else: plan.append(e)
	if OS.get_cmdline_user_args().has("--lag"):           # v42: the whole story without screenshots, only the SPIKE lines matter
		plan = []; game.set_meta("spawn_timing", true)
		for st in STORY_PLAN: plan.append([st[0], "nop" if st[1] == "shot" else st[1], st[2]])
	if OS.get_cmdline_user_args().has("--room"): plan = [[1.5, "god", ""], [0.1, "dlg", "1"], [0.1, "story", ""], [3.0, "tp", "-16,86.5,3.14"],
		[1.0, "shot", "q1"], [1.0, "shot", "q2"], [1.0, "shot", "q3"], [1.0, "shot", "q4"], [20.0, "until", "amb"], [0.1, "killamb", ""], [20.0, "until", "reach"],
		[0.1, "tp", "26.0,58.25,1.57"], [1.2, "shot", "r0"], [20.0, "until", "hearth"], [0.3, "shot", "rf"], [0.1, "tp", "27.6,58.0,1.9"], [3.5, "shot", "rh0"], [0.1, "forcee", ""], [0.9, "shot", "rh1"], [20.0, "until", "house"], [0.1, "noe", ""], [1.0, "shot", "rl"], [1.5, "shot", "r1"], [2.0, "shot", "r2"], [2.0, "shot", "r3"], [2.0, "shot", "r4"], [2.0, "shot", "r5"], [2.0, "shot", "r6"], [2.0, "shot", "r7"],
		[30.0, "until", "to_square"], [0.6, "shot", "r8"], [0.1, "quit", ""]]
	if OS.get_cmdline_user_args().has("--cmp"): plan = [[1.5, "god", ""], [0.1, "dlg", "1"], [0.1, "story", ""], [4.6, "shot", "s_start"], [0.1, "perfinfo", ""],
		[2.0, "perf", "start"], [0.1, "tp", "-16,92,3.14"], [1.2, "shot", "start_tp"], [2.0, "perf", "start_tp"],
		[0.1, "tp", "-12,70,1.57"], [1.5, "shot", "street"], [2.0, "perf", "street"], [0.1, "tp", "0,12,3.14"], [1.5, "shot", "square"], [2.0, "perf", "square"],
		[0.1, "mrow", ""], [0.6, "shot", "mice_row"], [0.1, "mrow_back", ""], [0.6, "shot", "mice_row_back"], [0.1, "mcrowd", ""], [2.0, "perf", "mice_crowd"], [0.8, "shot", "mice_crowd"], [0.1, "unlock", ""],
		[0.1, "menu", ""], [3.0, "shot", "menu"], [2.0, "perf", "menu"], [0.1, "play", ""], [0.3, "lineup", ""], [0.6, "shot", "mice_front"],
		[0.1, "lineup_back", ""], [0.5, "shot", "mice_back"], [0.1, "unlock", ""], [3.0, "shot", "match"], [2.0, "perf", "match"], [0.1, "quit", ""]]
	if OS.get_cmdline_user_args().has("--menuperf"): plan = [[0.5, "novsync", ""], [4.0, "perf", "menu0"], [0.1, "shot", "menu0"], [0.1, "menuinfo", ""], [0.1, "quit", ""]]
	if OS.get_cmdline_user_args().has("--mice"): plan = [[1.5, "god", ""], [0.1, "dlg", "1"], [0.1, "story", ""], [4.0, "mrow", ""], [0.1, "nowind", ""], [0.8, "shot", "m_row"],
		[0.1, "mrow", "close"], [0.5, "shot", "m_close"], [0.1, "mrow_back", "close"], [0.5, "shot", "m_close_back"], [0.1, "quit", ""]]
	if OS.get_cmdline_user_args().has("--playbtn"): plan = [[2.5, "pressplay", ""], [2.0, "shot", "after_play"], [0.1, "key", "esc"], [4.0, "shot", "story_begun"], [0.1, "quit", ""]]
	if OS.get_cmdline_user_args().has("--battle40"): plan = [[1.5, "god", ""], [0.1, "dlg", "1"], [0.1, "story", ""], [3.0, "toarena", ""], [0.1, "tp", "0,30,3.14"],
		[0.5, "pickab", ""], [20.0, "until", "battle"], [3.0, "count", ""], [0.1, "shot", "b_wave1"], [0.1, "novsync", ""], [2.0, "perf", "battle1"],
		[0.1, "killall", ""], [4.5, "count", ""], [0.1, "shot", "b_wave2"], [2.0, "perf", "battle2"], [0.1, "killall", ""], [4.5, "count", ""], [0.1, "shot", "b_wave3"], [2.0, "perf", "battle3"], [0.1, "quit", ""]]
	if OS.get_cmdline_user_args().has("--fire"): plan = [[1.5, "god", ""], [0.1, "dlg", "1"], [0.1, "story", ""], [5.0, "tp", "-18.2,91.2,-0.4"], [1.5, "shot", "fire1"], [0.1, "tp", "19.0,70.5,0.8"], [1.5, "shot", "fire2"], [0.1, "tp", "-11.1,92.5,3.14"], [0.1, "nowind", ""], [1.0, "shot", "gate"], [0.1, "quit", ""]]
	if OS.get_cmdline_user_args().has("--top"): plan = [[1.5, "god", ""], [0.1, "dlg", "1"], [0.1, "story", ""], [3.0, "nowind", ""], [0.1, "topview", "0,0,64,top_square"], [0.5, "shot", "top_square"],
		[0.1, "topview", "0,58,90,top_route"], [0.5, "shot", "top_route"], [0.1, "dumpcol", ""], [0.1, "colgrid", ""], [0.1, "quit", ""]]
	if OS.get_cmdline_user_args().has("--perf"): plan = [[1.5, "god", ""], [0.1, "dlg", "1"], [0.1, "story", ""], [4.0, "perfinfo", ""],
		[0.1, "tp", "-16,92,3.14"], [2.0, "perf", "start"], [0.1, "tp", "-12,70,1.57"], [2.0, "perf", "street"], [0.1, "tp", "21.5,58.25,1.57"], [2.0, "perf", "door"],
		[0.1, "tp", "18,50,4.71"], [2.0, "perf", "corner"], [0.1, "tp", "0,30,3.14"], [2.0, "perf", "to_square"], [0.1, "tp", "0,12,3.14"], [2.0, "perf", "square"],
		[0.1, "tp", "-8,-8,0.78"], [2.0, "perf", "square_back"], [0.1, "quit", ""]]
	if OS.get_cmdline_user_args().has("--abil"): plan = [[1.5, "god", ""], [0.1, "dlg", "1"], [0.1, "story", ""], [3.0, "toarena", ""], [0.1, "tp", "0,30,3.14"],
		[0.5, "pickab", ""], [1.2, "shot", "a_cards"], [20.0, "until", "battle"], [2.5, "abil", ""], [0.5, "aimat", ""], [0.4, "shot", "a_slow1"], [0.1, "release", ""], [0.35, "shot", "a_slow2"],
		[0.6, "shot", "a_slow3"], [0.1, "abiloff", ""], [1.0, "shot", "a_slow4"], [0.1, "phase", ""], [0.1, "quit", ""]]
	if OS.get_cmdline_user_args().has("--boss"): plan = [[1.5, "god", ""], [0.1, "story", ""], [5.0, "spawnboss", ""], [0.4, "bosscam", ""], [0.3, "shot", "k_face"], [0.1, "bosscam2", ""], [0.3, "shot", "k_side"], [0.1, "bosscam", ""], [0.1, "bgest", "boss_appear"], [1.2, "shot", "k_appear"], [0.1, "bgest", "boss_attack"], [0.45, "shot", "k_attack"], [0.1, "bgest", "boss_summon"], [0.7, "shot", "k_summon"], [0.1, "bgest", "boss_defeat"], [1.4, "shot", "k_defeat"], [0.1, "quit", ""]]
	if OS.get_cmdline_user_args().has("--creator"): plan = [[1.5, "god", ""], [0.1, "story", ""], [3.0, "mkcreator", ""], [0.1, "ccam", "0,2.0,3.6"], [0.5, "shot", "c_front"], [0.1, "ccam", "2.4,2.2,2.6"], [0.3, "shot", "c_34"], [0.1, "ccam", "0.6,2.5,1.2"], [0.3, "shot", "c_face"], [0.1, "ccam", "-2.8,1.8,-1.5"], [0.3, "shot", "c_back"], [0.1, "ctalk", ""], [0.4, "ccam", "1.2,1.4,4.6"], [0.3, "shot", "c_talk"], [0.1, "craise", ""], [0.5, "shot", "c_raise"], [0.1, "quit", ""]]
	if OS.get_cmdline_user_args().has("--house"): plan = [[1.5, "god", ""], [0.1, "dlg", "1"], [0.1, "story", ""], [0.1, "dbg", "a"], [3.0, "dbg", "b"], [0.1, "noe", ""], [0.1, "tp", "26.0,58.25,1.57"], [0.05, "dbg", "c"], [0.1, "roomcam", "25.3,54.8,2.5,28.5,58.2"], [0.6, "shot", "r1"], [0.1, "roomcam", "30.7,54.8,2.5,27.5,58.5"], [0.4, "shot", "r2"], [0.1, "roomcam", "30.7,61.7,2.5,27.5,57.5"], [0.4, "shot", "r3"], [0.1, "roomcam", "25.3,61.7,2.5,28.5,57.0"], [0.4, "shot", "r4"], [0.1, "roomcam", "25.3,54.8,2.0,30,60"], [0.4, "shot", "r5"], [0.1, "quit", ""]]
	if OS.get_cmdline_user_args().has("--faces"):
		plan = [[2.0, "classic", ""], [0.6, "face", ""], [0.4, "emo", ""], [0.6, "shot", "f_neutral"], [0.1, "emo", "happy"], [0.7, "shot", "f_happy"],
			[0.1, "emo", "angry"], [0.7, "shot", "f_angry"], [0.1, "emo", "surprised"], [0.7, "shot", "f_surprised"], [0.1, "emo", "sad"], [0.7, "shot", "f_sad"],
			[0.1, "emo", ""], [0.1, "talk", "1"], [0.45, "shot", "f_talk"], [0.1, "talk", "0"], [0.4, "gest", "dance"], [0.5, "body", ""], [0.3, "shot", "f_dance"],
			[0.1, "gest", "bow"], [0.6, "shot", "f_bow"], [0.1, "gest", "shake"], [0.35, "shot", "f_shake"], [0.1, "quit", ""]]
	if OS.get_cmdline_user_args().has("--shop31"): plan = [[2.0, "coins", ""], [0.1, "resetdaily", ""], [0.1, "shop", ""], [3.0, "shot", "v_daily"], [0.1, "action", ""], [0.6, "shot", "v_daily_modal"],
		[0.1, "giftclick", "0"], [2.2, "shot", "v_daily_open"], [0.1, "close", ""],
		[0.1, "seltab", "sets"], [0.1, "pick", "set:prince"], [1.5, "shot", "v_prince"], [0.1, "pick", "set:frost"], [1.2, "shot", "v_frost"],
		[0.1, "pick", "set:snowman"], [1.2, "shot", "v_snowman"], [0.1, "pick", "set:bauble"], [1.2, "shot", "v_bauble"], [0.1, "pick", "set:knight"], [1.2, "shot", "v_knight"],
		[0.1, "seltab", "hat"], [0.1, "pick", "hat:crown"], [1.2, "shot", "v_crown"], [0.1, "pick", "hat:clock_hat"], [1.2, "shot", "v_reward"],
		[0.1, "seltab", "back"], [0.1, "pick", "back:rocket"], [0.1, "spin", ""], [1.6, "shot", "v_rocket"], [0.1, "seltab", "skin"], [0.1, "pick", "skin:prince"], [1.2, "shot", "v_skins"],
		[0.1, "wear", "set:prince"], [0.1, "menu", ""], [0.1, "play", ""], [6.0, "shot", "v_match"], [0.1, "throwfx", ""], [0.12, "shot", "v_trail"], [0.1, "over", ""], [5.0, "shot", "v_gifts"],
		[0.1, "giftclick", "0"], [0.4, "shot", "v_gift_shake"], [0.1, "giftclick", "1"], [1.6, "shot", "v_gifts_open"], [0.1, "quit", ""]]
	if OS.get_cmdline_user_args().has("--shop34"): plan = [[2.0, "coins", ""], [0.1, "resetdaily", ""], [0.1, "shop", ""], [3.0, "shot", "w_deals"],
		[0.1, "seltab", "sets"], [1.5, "shot", "w_sets"], [0.1, "seltab", "hat"], [0.1, "pick", "hat:crown"], [1.8, "shot", "w_hat_zoom"],
		[0.1, "seltab", "back"], [0.1, "pick", "back:cape_blue"], [2.2, "shot", "w_back"],
		[0.1, "seltab", "skin"], [0.1, "filter", "f_new"], [0.1, "sort", "sort_rar"], [1.6, "shot", "w_filter"], [0.1, "filter", "f_all"], [0.1, "sort", "sort_rar"],
		[0.1, "seltab", "balls"], [0.1, "pickball", "ball_star"], [1.8, "shot", "w_ball_star"], [0.1, "action", ""], [0.4, "yes", ""], [1.2, "shot", "w_ball_bought"],
		[0.1, "pickball", "ball_candy"], [1.2, "shot", "w_ball_candy"],
		[0.1, "seltab", "looks"], [0.1, "action", ""], [1.2, "shot", "w_looks"], [0.1, "picklook", "1"], [0.8, "shot", "w_looks2"],
		[0.1, "menu", ""], [0.1, "play", ""], [6.0, "throwfx", ""], [0.15, "shot", "w_throw"], [0.1, "quit", ""]]
	if OS.get_cmdline_user_args().has("--comic38"): plan = [[2.0, "comic", ""], [1.2, "shot", "c1"], [0.2, "key", "right"], [1.0, "shot", "c2"], [0.1, "fs", ""], [1.5, "shot", "c2_fs"], [0.2, "key", "right"], [0.3, "key", "right"], [0.3, "key", "right"], [1.0, "shot", "c5_fs"], [0.2, "key", "enter"], [2.5, "shot", "after"], [0.1, "fs", ""], [0.5, "quit", ""]]
	if OS.get_cmdline_user_args().has("--fs36"): plan = [[3.0, "fs", ""], [1.5, "shot", "fs_on"], [0.5, "fs", ""], [1.5, "shot", "fs_off"], [0.1, "quit", ""]]
	if OS.get_cmdline_user_args().has("--menu35"): plan = [[7.4, "shot", "m_gift"], [1.2, "shot", "m_gift2"], [3.0, "shot", "m_thief1"], [2.4, "shot", "m_wave"], [0.9, "shot", "m_hop"], [0.4, "shot", "m_run"], [0.1, "quit", ""]]
	if OS.get_cmdline_user_args().has("--frost"): plan = [[1.5, "god", ""], [0.1, "play", ""], [2.0, "frosthit", ""], [0.15, "shot", "f_hit"], [0.1, "frostme", ""], [1.2, "shot", "f_frozen"], [0.1, "frostmice", ""], [1.0, "mousecam", ""], [0.3, "shot", "f_mice"], [0.1, "quit", ""]]
	if OS.get_cmdline_user_args().has("--route"): plan = [[1.5, "god", ""], [0.1, "story", ""], [2.0, "routecheck", ""], [0.1, "quit", ""]]
	if OS.get_cmdline_user_args().has("--modes"): plan = [[2.0, "modes", ""], [1.6, "shot", "u_modes"], [0.1, "hovermode", ""], [0.6, "shot", "u_modes_hover"], [0.1, "quit", ""]]
	if OS.get_cmdline_user_args().has("--ach"): plan = [[2.0, "achscreen", ""], [2.2, "shot", "u_ach"], [0.1, "quit", ""]]


var cine: Array = []
func _cine_t(n: String) -> Vector3:
	var st = game.story
	match n:
		"player": return game.player.position
		"boss": return st.boss.position if st and st.boss and is_instance_valid(st.boss) else Vector3.ZERO
		"survivor": return st.survivor.position if st and st.survivor and is_instance_valid(st.survivor) else Vector3.ZERO
		"amb0": return st.amb[0].position if st and st.amb.size() > 0 and is_instance_valid(st.amb[0]) else Vector3.ZERO
	return Vector3.ZERO


func _apply_cine() -> void:
	## trailer camera: eye in A's frame facing B (x right, y up, z towards B), looking at A or B
	var a := _cine_t(cine[0]); var b := _cine_t(cine[1])
	var f := Vector3(b.x - a.x, 0, b.z - a.z); f = f.normalized() if f.length() > 0.01 else Vector3(0, 0, 1)
	var r := Vector3.UP.cross(f).normalized()
	var eye := a + r * float(cine[2]) + Vector3.UP * float(cine[3]) + f * float(cine[4])
	var at := (a if cine[5] == "A" else b) + Vector3(0, float(cine[6]), 0)
	game.set_meta("cam_lock", true); game.cam.h_offset = 0.0; game.cam.fov = float(cine[7])
	game.cam.global_position = eye; game.cam.look_at(at)


var _spike_us := 0
var _clock := 0.0
func _process(dt: float) -> void:
	t += dt
	if cine.size() >= 8: _apply_cine()
	# v42: every frame slower than 40 ms is printed with where the game was, to find hitches
	var now := Time.get_ticks_usec()
	_clock += dt
	if _spike_us == 0: RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	if _spike_us > 0 and now - _spike_us > 70000 and _clock > 1.5:
		var ph := ""
		if game and game.get("story") and is_instance_valid(game.story): ph = str(game.story.phase)
		var vp := get_viewport().get_viewport_rid()
		print("SPIKE %.0f ms  at=%.1f step=%d mode=%s phase=%s  proc=%.1f phys=%.1f rcpu=%.1f rgpu=%.1f objs=%d" % [(now - _spike_us) / 1000.0, _clock, step, str(game.mode) if game else "", ph,
			Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
			RenderingServer.viewport_get_measured_render_time_cpu(vp), RenderingServer.viewport_get_measured_render_time_gpu(vp), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)])
	_spike_us = now
	if step >= plan.size(): return
	var s: Array = plan[step]
	if s[1] == "until":
		# hold the plan until the story reaches a phase (s[0] = time-out)
		if game.story and game.story.phase != s[2] and t < s[0]: return
		print("UNTIL ", s[2], " -> ", game.story.phase if game.story else "-", " after ", snappedf(t, 0.1))
		t = 0.0; step += 1; return
	if t < s[0]: return
	t = 0.0; step += 1
	match s[1]:
		"shot":
			var img := get_viewport().get_texture().get_image()
			img.save_png(dir + "/" + s[2] + ".png"); print("SHOT ", s[2])
		"shop": game.ui.show_shop()
		"hoverplay": game.preview.play_gesture("salute", 99.0)
		"coins": G.coins = 2000; G.coins_changed.emit()
		"seltab":
			game.ui.shop_tab = s[2]; game.ui.sel = game.ui._default_sel(s[2]); game.rebuild_preview(); game.ui._shop_refresh()
			if s[2] == "sets": game.ui.sel = {"kind": "set", "id": "royal"}; game.rebuild_preview(); game.ui._shop_refresh()
		"pickdeal": var d = G.deals()[0]; game.ui._select({"kind": "item", "id": d, "slot": G.slot_of(d)})
		"resetdaily": G.daily_day = -1
		"filter": game.ui.shop_filter = s[2]; game.ui._shop_refresh()
		"sort": game.ui.shop_sort = "" if game.ui.shop_sort == s[2] else s[2]; game.ui._shop_refresh()
		"comic": game.ui._show(game.ui.modes); game.start_story()
		"key":
			var ev := InputEventKey.new(); ev.pressed = true; ev.keycode = {"right": KEY_RIGHT, "left": KEY_LEFT, "enter": KEY_ENTER, "esc": KEY_ESCAPE}[s[2]]
			Input.parse_input_event(ev)
		"fs": game.ui.toggle_fullscreen(); print("FS_MODE ", DisplayServer.window_get_mode())
		"pickball": game.ui._select({"kind": "ball", "id": s[2]})
		"picklook": game.ui._select({"kind": "look", "id": int(s[2])})
		"pick":
			var pp: PackedStringArray = s[2].split(":")
			if pp[0] == "set": game.ui._select({"kind": "set", "id": pp[1]})
			else: game.ui._select({"kind": "item", "id": pp[1], "slot": pp[0]})
		"wear":
			var st2 := G.set_def(s[2].split(":")[1])
			for k in st2["of"]:
				if not G.owned.has(st2["of"][k]): G.owned.append(st2["of"][k])
				G.outfit[k] = st2["of"][k]
			G.save_game(); game.rebuild_preview()
		"giftclick":
			var k2 := int(s[2]); var i2 := 0
			for n in game.ui.modal.find_children("*", "Control", true, false):
				if n.has_node("lid"):
					if i2 == k2:
						var ev := InputEventMouseButton.new(); ev.pressed = true; ev.button_index = MOUSE_BUTTON_LEFT; n.gui_input.emit(ev)
					i2 += 1
		"throwfx":
			game.player.snow = 3; game._on_threw(game.player, game.player.position + Vector3(0, 1.6, 0), Vector3(0, 2, 0).rotated(Vector3.UP, 0) + (game.cam.global_transform.basis.z * -14.0))
		"pausegame": game.pause()
		"resumegame": game.resume()
		"action": game.ui._shop_action(); print("ACTION sel=", game.ui.sel, " modal=", game.ui.modal, " coins=", G.coins, " footer=", game.ui.shop_info.text)
		"yes":
			for b in game.ui.modal.find_children("*", "Button", true, false):
				if b.text == G.t("buy").to_upper(): b.pressed.emit()
		"close": game.ui._close_modal(); game.ui._shop_refresh()
		"settings": game.ui._show(game.ui.settings)
		"modes": game.ui._show(game.ui.modes)
		"hovermode":
			var bs: Array = game.ui.modes.find_children("*", "Button", true, false).filter(func(b): return b.custom_minimum_size.y > 300)
			if bs.size() > 1: bs[1].mouse_entered.emit()
		"menu": game.ui.show_menu(); game.zoom = 1.0
		"tab_hat": game.ui.shop_tab = "hat"; game.ui._shop_refresh()
		"tab_hands": game.ui.shop_tab = "hands"; game.ui.sel = {"kind": "item", "slot": "hands", "id": "mittens_kz"}; game.rebuild_preview(); game.ui._shop_refresh()
		"try_mantle": game.ui.shop_tab = "back"; game.ui.sel = {"kind": "item", "slot": "back", "id": "cape_blue"}; game.rebuild_preview(); game.ui._shop_refresh()
		"spin": game.turn_preview(0.0); game.yaw_vel = 4.2
		"zoom": game.zoom = 0.7
		"ach": G.ach.clear(); G.ach_prog.clear(); G.ach_add("freeze5", 5); G.ach_add("victory")
		"achscreen": game.ui.show_achievements()
		"lineup", "lineup_back":
			game.S["countdown"] = 99.0
			var ms: Array = []
			for u in game.units:
				if u.team == 1: ms.append(u)
			var i := 0
			for u in ms:
				u.position = Vector3(-14.0 + i * 1.5, 0, -6.0); u.yaw = 0.0 if s[1] == "lineup" else PI; u.rotation.y = u.yaw; u.vel = Vector3.ZERO
				u.in_crouch = s[1] == "lineup_back" and i % 2 == 1
				i += 1
			game.set_meta("cam_lock", true); game.cam.fov = 40; game.cam.h_offset = 0
			game.cam.global_position = Vector3(-14.0 + (ms.size() - 1) * 0.75, 1.3, -6.0 + (6.5 if s[1] == "lineup" else -6.5)); game.cam.look_at(Vector3(-14.0 + (ms.size() - 1) * 0.75, 0.9, -6.0))
		"mrow", "mrow_back", "mcrowd":
			# v39 compare: all mouse kinds in a row on the square (or a crowd of 24 for the perf count), fixed camera
			var vs := ["private", "drummer", "grenadier", "scout", "officer", "general", "king"]
			if not game.has_meta("mrow_units"):
				var arr: Array = []
				for i in (24 if s[1] == "mcrowd" else vs.size()):
					var v: String = vs[i % vs.size()]
					var u: Unit = game._spawn(1, "king" if v == "king" else "mouse", "" if v == "king" else v, {})
					u.set_physics_process(false); u.set_process(false); arr.append(u)
				game.set_meta("mrow_units", arr)
			var us: Array = game.get_meta("mrow_units")
			if s[1] == "mcrowd":
				for i in range(us.size(), 24):
					var v2: String = vs[i % vs.size()]
					var u2: Unit = game._spawn(1, "king" if v2 == "king" else "mouse", "" if v2 == "king" else v2, {})
					u2.set_physics_process(false); u2.set_process(false); us.append(u2)
			var n := us.size(); var cols := 7 if n == 7 else 8
			for i in n:
				var u3: Unit = us[i]
				u3.position = Vector3(-6.3 + (i % cols) * (2.1 if n == 7 else 1.8), 0, 9.0 - int(i / cols) * 2.2)
				u3.yaw = PI if s[1] == "mrow_back" else 0.0; u3.rotation.y = u3.yaw
			game.set_meta("cam_lock", true); game.cam.fov = 40; game.cam.h_offset = 0
			var cz := 9.0 + (-13.0 if s[1] == "mrow_back" else 13.0) if n == 7 else 22.0
			game.cam.global_position = Vector3(0, 1.4 if n == 7 else 4.0, cz); game.cam.look_at(Vector3(0, 0.9, 9.0 if n == 7 else 6.0))
			if s[2] == "close":
				var zc := 9.0 + (-4.6 if s[1] == "mrow_back" else 4.6)
				game.cam.global_position = Vector3(0, 1.2, zc); game.cam.look_at(Vector3(0, 0.85, 9.0))
		"novsync": DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		"menuinfo":
			var groups := {}
			for mi in game.get_tree().root.find_children("*", "GeometryInstance3D", true, false):
				var g3 := mi as GeometryInstance3D
				if not g3.is_visible_in_tree(): continue
				var key := str(g3.get_path()).replace("/root/", "").get_slice("/", 1) + "/" + g3.get_class()
				if not groups.has(key): groups[key] = [0, 0, 0]
				groups[key][0] += 1
				if g3 is MeshInstance3D and (g3 as MeshInstance3D).mesh:
					var m: Mesh = (g3 as MeshInstance3D).mesh; groups[key][1] += m.get_surface_count()
					for i in m.get_surface_count(): groups[key][2] += m.surface_get_array_index_len(i) / 3
			for k in groups: print("VIS ", k, " n=", groups[k][0], " surf=", groups[k][1], " tris=", groups[k][2])
		"nowind":
			if game.world.drift: game.world.drift.visible = false
			game.world.snow.visible = false
		"pressplay":
			for bt in game.ui.menu.find_children("*", "Button", true, false):
				if bt.has_meta("menu_item"): print("PRESS first menu item, mode before=", game.mode); (bt as Button).pressed.emit(); break
			print("MODE after=", game.mode)
		"count":
			var nn := 0; var mm := 0
			for u in game.units:
				if u.has_meta("gone") or not u.visible: continue
				if u.team == 0: nn += 1
				elif not u.is_frozen(): mm += 1
			print("COUNT phase=", game.story.phase, " wave=", game.story.wave, " nutcrackers=", nn, " mice_active=", mm)
		"topview":
			var tv: PackedStringArray = s[2].split(",")
			game.set_meta("cam_lock", true); game.cam.projection = Camera3D.PROJECTION_ORTHOGONAL; game.cam.size = float(tv[2])
			game.cam.far = 400.0; game.cam.h_offset = 0.0
			game.cam.global_position = Vector3(float(tv[0]), 120.0, float(tv[1])); game.cam.rotation = Vector3(-PI / 2, 0, 0)
			game.ui.visible = false
			for c in game.ui.get_children(): if c is CanvasItem: c.visible = false
		"dumpcol":
			var w = game.world
			var ws: Array = []
			for x in w.walls: ws.append([x.a.x, x.a.y, x.b.x, x.b.y, x.h])
			var ps: Array = []
			for p in w.piles: ps.append([p["pos"].x, p["pos"].z, (p["mesh"] as MeshInstance3D).scale.x])
			var d := {"colliders": w.colliders, "walls": ws, "piles": ps, "walk": w.walk, "boxes": w.boxes}
			var f := FileAccess.open(dir + "/col.json", FileAccess.WRITE); f.store_string(JSON.stringify(d)); f.close()
			print("DUMPED")
		"colgrid":
			var pl: Unit = game.player; var keep := pl.position; var out: Array = []
			var x := -32.0
			while x <= 32.0:
				var z := -26.0
				while z <= 100.0:
					var p0 := Vector3(x, 0, z); pl.position = p0; game.collide(pl)
					if Vector2(pl.position.x - x, pl.position.z - z).length() > 0.05: out.append([x, z])
					z += 0.5
				x += 0.5
			pl.position = keep
			var f := FileAccess.open(dir + "/grid.json", FileAccess.WRITE); f.store_string(JSON.stringify(out)); f.close()
			print("GRID ", out.size())
		"howto": game.ui._show(game.ui.howto)
		"play": game.start_match()
		"bot":
			game.player.set_meta("ai", {"think": 0.0, "throw_t": 0.5, "target": null, "pile": null, "strafe": 1.0, "last": Vector3.ZERO, "stuck": 0.0, "unstick": 0.0, "u": Vector2.ZERO, "charge_for": 0.0, "aim": Vector3.ZERO, "crouch_t": 0.0, "build_cd": 99.0})
			game.set_meta("autopilot", true)
		"crouch":
			game.get_meta("autopilot"); game.player.get_meta("ai")["crouch_t"] = 1.5
		"build":
			game.player.unfreeze(); game.player.cancel_charge(); game.player.on_ground = true; game.player.building = null; game.player.position = Vector3(-8, 0, 3); game.player.yaw = PI / 2; game.player.snow = 6; game.player.in_move = Vector2.ZERO; game.player.vel = Vector3.ZERO
			game.player.get_meta("ai")["unstick"] = 0.0
			game.set_meta("autopilot", false); game.player.in_move = Vector2.ZERO; game.player.in_crouch = false
			print("BUILD ", game.player.start_build(game), " ch ", game.player.charging, " can ", game.can_build(game.player.position + Vector3(1.05, 0, 0)))
		"wallcam":
			for u in game.units: if u.team == 1: u.position = Vector3(40, 0, 25)
			var w: SnowWall = game.world.walls[-1]
			game.set_meta("cam_lock", true); game.cam.fov = 50; game.cam.h_offset = 0
			var c: Vector3 = w.global_position
			game.cam.global_position = c + w.global_transform.basis.z * 3.2 + Vector3(1.6, 1.6, 0); game.cam.look_at(c + Vector3(0, 0.6, 0))
		"camside": game.cam_yaw = PI * 0.95; game.cam_pitch = -0.25
		"face", "back":
			game.set_meta("cam_lock", true)
			var pv: Unit = game.preview
			var head: Vector3 = pv.global_position + Vector3(0, 1.25, 0)
			var dirv := Vector3(sin(pv.yaw), 0, cos(pv.yaw)) * (1.0 if s[1] == "face" else -1.0)
			game.cam.h_offset = 0; game.cam.fov = 40
			game.cam.global_position = head + dirv * 1.9 + Vector3(0, 0.05, 0); game.cam.look_at(head)
		"classic": G.outfit = {"skin": "classic"}; game.ui.sel = {}; game.rebuild_preview()
		"emo": game.preview.set_emotion(s[2], 99.0)
		"talk": game.preview.talking = s[2] == "1"
		"gest": game.preview.play_gesture(s[2], 99.0)
		"body":
			var pv: Unit = game.preview
			var c: Vector3 = pv.global_position + Vector3(0, 0.85, 0)
			var dv := Vector3(sin(pv.yaw), 0, cos(pv.yaw))
			game.cam.global_position = c + dv * 3.4 + Vector3(0, 0.3, 0); game.cam.look_at(c)
		"blinkshut":
			game.preview.visible = true; game.preview.blink_t = 0.0; game.preview.blink_ph = 0.07
			game.preview.set_meta("hold_blink", true)
		"unhold": game.preview.remove_meta("hold_blink")
		"unlock": game.remove_meta("cam_lock"); game.cam.fov = 62; if game.S.get("countdown", 0.0) > 50.0: game.S["countdown"] = 3.0
		"scoop":
			game.set_meta("autopilot", false)
			var pl = game.world.piles[0]
			game.player.unfreeze(); game.player.cancel_charge(); game.player.building = null
			game.player.position = pl["pos"] + Vector3(1.75, 0, 0.3); game.player.snow = 1
			game.set_meta("force_scoop", true)
		"scoopcam":
			game.set_meta("cam_lock", true)
			var pp: Vector3 = game.player.position
			game.cam.global_position = pp + Vector3(0.2, 1.3, 2.2); game.cam.look_at(pp + Vector3(-0.5, 0.5, 0))
		"over": game.S["score"][0] = 30; game.end_match()
		"quit": get_tree().quit()
		"god": game.set_meta("god", true)
		"nohud":
			game.ui.visible = false
			for c in game.ui.get_children(): if c is CanvasItem: c.visible = false
		"cineoff": cine = []
		"cine": cine = Array(s[2].split(","))
		"uit":
			var t0 := Time.get_ticks_usec()
			match str(s[2]):
				"dlg": game.ui.dialog_line("Мышиный патруль", Color(1, 0.8, 0.4), "Стоять! Кто идёт? Щелкунчик?! Хватайте его, ребята — король будет доволен!")
				"dlg2": game.ui.dialog_line("Щелкунчик", Color(1, 0.8, 0.4), "Ещё одна строка: проверим, будет ли второй раз быстрее. Ёлка, ветер, зима.")
				"big": game.ui.big("Мышиный король идёт!", 2.0)
				"chap": game.ui.chapter("Глава 3", "Подарки")
				"hide": game.ui.dialog_hide()
			print("UIT %s call %.1f ms" % [s[2], (Time.get_ticks_usec() - t0) / 1000.0])
		"frosthit": game.ui.frost_hit()
		"frostme":
			for u in game.units:
				if u.team == 1: game._freeze(game.player, u, false); break
		"frostmice":
			for u in game.units:
				if u.team == 1 and not u.is_frozen(): game._freeze(u, game.player, false)
		"mousecam":
			var mu: Unit = null
			for u in game.units:
				if u.team == 1: mu = u; break
			if mu:
				game.set_meta("cam_lock", true)
				game.cam.global_position = mu.position + Vector3(1.5, 1.6, 2.6); game.cam.look_at(mu.position + Vector3(0, 0.9, 0))
		"spawnboss":
			var kb: Unit = game._spawn(1, "king", "general", {"mskin": "king"}); kb.make_boss(1.55)
			kb.position = Vector3(9, 0, -9); game.story.boss = kb; game.story.phase = "idle"
		"bgest":
			var kb2: Unit = game.story.boss
			kb2.play_gesture(s[2], 3.0); kb2.set_emotion({"boss_appear": "happy", "boss_attack": "angry", "boss_summon": "sly", "boss_defeat": "sad"}.get(s[2], "sly"), 3.0)
		"bosscam", "bosscam2":
			var b: Unit = game.story.boss
			b.yaw = 0.0; b.rotation.y = 0.0; b.in_move = Vector2.ZERO
			game.set_meta("cam_lock", true); game.cam.fov = 40; game.cam.h_offset = 0
			var off := Vector3(0, 3.2, 9.5) if s[1] == "bosscam" else Vector3(6.5, 4.2, 5.0)
			game.cam.global_position = b.position + off; game.cam.look_at(b.position + Vector3(0, 2.6, 0))
		"story": game.set_meta("skip_comic", true); game.ui._show(game.ui.modes); game.start_story()
		"tp":
			var a: PackedStringArray = s[2].split(",")
			var pp: Unit = game.player
			pp.position = Vector3(float(a[0]), 0, float(a[1])); pp.vel = Vector3.ZERO
			game.cam_yaw = float(a[2]); game.cam_pitch = -0.12; game.cam_pos = pp.position + Vector3(-sin(game.cam_yaw) * 3.4, 2.0, -cos(game.cam_yaw) * 3.4)
			if game.story and game.story.survivor and game.story.survivor.has_meta("follow"): game.story.survivor.position = pp.position + Vector3(1.5, 0, 1.5)
		"routecheck":
			for pair in [[Vector3(-16, 0, 92), Vector3(0, 0, 0)], [Vector3(22.9, 0, 58.2), Vector3(0, 0, 3)], [Vector3(0, 0, 3), Vector3(-16, 0, 90)], [Vector3(10, 0, 72), Vector3(20, 0, 44)]]:
				var q: Vector3 = pair[0]; var steps := 0
				while steps < 800 and q.distance_to(pair[1]) > 1.0:
					var r: Vector2 = game.world.route(q, pair[1])
					q = game.world.clamp_walk(q + Vector3(r.x, 0, r.y) * 0.5, 0.45); steps += 1
				print("ROUTE ", pair[0], " -> ", pair[1], " steps ", steps, " end ", q)
		"forcee": game.set_meta("force_e", true)
		"noe": game.remove_meta("force_e")
		"camback": game.cam_yaw = 0.0; game.cam_pitch = 0.05; game.player.position = Vector3(0, 0, 12)
		"killall":
			for u in game.units.duplicate():
				if u.team == 1 and not u.is_frozen() and not u.has_meta("boss"): game._freeze(u, game.player, false)
			print("PHASE ", game.story.phase)
		"bosshp": game.story.boss.hp = int(s[2])
		"dlg":
			game.set_meta("autotest_dlg", true); game.set_meta("autotest_choice", int(s[2]))
			if OS.get_cmdline_user_args().has("--slow"): game.set_meta("autotest_ability", 1)
		"mkcreator":
			var cr := Creator.new(); game.add_child(cr); cr.position = Vector3(0, 0, 9.5); game.set_meta("cr", cr)
			game.player.position = Vector3(0, 0, 18); game.story.phase = "x"
		"ccam":
			var q: PackedStringArray = s[2].split(","); var cr: Node3D = game.get_meta("cr")
			game.set_meta("cam_lock", true); game.cam.fov = 45
			game.cam.global_position = cr.global_position + Vector3(float(q[0]), float(q[1]), float(q[2]))
			game.cam.look_at(cr.global_position + Vector3(0, 1.7 if float(q[1]) < 2.4 else 2.3, 0))
		"campos": print("CAM ", game.cam.global_position, " P ", game.player.position, " lock ", game.has_meta("cam_lock"), " ph ", game.story.phase)
		"ctalk": game.get_meta("cr").talking = true
		"craise": game.get_meta("cr").raise_staff()
		"roomcam":
			var q: PackedStringArray = s[2].split(",")
			game.story.cam_on = false; game.set_meta("cam_lock", true); game.story.set_process_input(false)
			game.story.seq = []
			game.cam.global_position = Vector3(float(q[0]), float(q[2]), float(q[1])); game.cam.fov = 70
			game.cam.look_at(Vector3(float(q[3]), 1.0, float(q[4])))
		"dbg": var sv = game.story.survivor; print("DBG ", s[2], " surv ", sv.position, " lie ", sv.model.rotation, " p ", game.player.position, " ph ", game.story.phase, " cam ", game.cam.global_position)
		"phase": print("PHASE ", game.story.phase, " t ", snappedf(game.story.pt, 0.1), " units ", game.units.size(), " score ", game.S.get("score"), " music ", game.sfx.mood_name, " playing ", game.sfx.mplayers[game.sfx.mcur].playing, " pos ", snappedf(game.sfx.mplayers[game.sfx.mcur].get_playback_position(), 0.1), " bus_db ", snappedf(AudioServer.get_bus_volume_db(game.sfx.music_bus), 0.1))
		"bwin": game.story._battle_end()
		"toarena":
			var st = game.story
			st.amb_on = false; for m in st.amb: if is_instance_valid(m): game.remove_unit(m)
			st.amb = []; st.amb_n = 2; st.amb2_up = true; st.talked3 = true
			st.survivor.position = Vector3(2, 0, 31); st._lie(st.survivor, false); st.survivor.set_meta("follow", true)
			st._give_bag(); st._armies(); st.phase = "arrive"
		"pickab": game.story._ability_pick()
		"perfinfo":
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); game.set_meta("prof", [0, 0, 0, 0, 0, 0, 0])
			var tot := 0
			for mi in game.world.city.find_children("*", "MeshInstance3D", true, false):
				var m: Mesh = (mi as MeshInstance3D).mesh; var v := 0
				for i in m.get_surface_count(): v += m.surface_get_array_index_len(i) / 3
				tot += v
				print("MESH ", mi.name, " surf=", m.get_surface_count(), " tris=", v, " aabb=", m.get_aabb().size.round(), " vis=", mi.is_visible_in_tree(), " shadow=", mi.cast_shadow)
			print("TOTAL TRIS ", tot)
			var lights: Array = game.find_children("*", "Light3D", true, false)
			print("LIGHTS ", lights.size())
			var groups := {}
			for g in game.get_tree().root.find_children("*", "GeometryInstance3D", true, false):
				if not (g as Node3D).is_visible_in_tree(): continue
				var path := str(g.get_path()).split("/")
				var key := "/".join(path.slice(0, mini(5, path.size())))
				groups[key] = groups.get(key, 0) + 1
			for k in groups: if groups[k] > 3: print("GEO ", k, " ", groups[k])
			for l in lights: if (l as Node3D).is_visible_in_tree(): print("LPATH ", l.get_path())
			for l in lights: print("LIGHT ", l.get_class(), " ", (l as Node3D).global_position.round(), " e=", l.light_energy, " sh=", l.shadow_enabled, " vis=", l.is_visible_in_tree(), " range=", l.get("omni_range"))
		"perf":
			var rs := RenderingServer
			if game.has_meta("prof"):
				var pr: Array = game.get_meta("prof"); var n: float = maxf(pr[6], 1)
				print("PROF bots=", snappedf(pr[0] / n / 1000.0, 0.01), " story=", snappedf(pr[1] / n / 1000.0, 0.01), " units=", snappedf(pr[2] / n / 1000.0, 0.01), " phys/cam=", snappedf(pr[3] / n / 1000.0, 0.01), " aim=", snappedf(pr[4] / n / 1000.0, 0.01), " hud=", snappedf(pr[5] / n / 1000.0, 0.01), " ms over ", n, " frames")
			game.set_meta("prof", [0, 0, 0, 0, 0, 0, 0])
			print("PERF ", s[2], " fps=", Engine.get_frames_per_second(), " draws=", rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " objs=", rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME), " prims=", rs.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " frame_ms=", snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.01))
		"killamb":
			for m in game.story.amb:
				if is_instance_valid(m) and not m.is_frozen(): m.remove_meta("idle"); game._hit_unit(m, game.player, m.position + Vector3(0, 1.0, 0))
		"aimat":
			var best: Unit = null; var bd := 1e9
			for u in game.units:
				if u.team == 1 and not u.is_frozen() and not u.has_meta("boss") and u.position.distance_to(game.player.position) < bd: bd = u.position.distance_to(game.player.position); best = u
			if best:
				var d: Vector3 = best.position - game.player.position
				game.cam_yaw = atan2(d.x, d.z); game.cam_pitch = -0.05
				game.player.snow = maxi(game.player.snow, 1); game.player.start_charge()
		"release": game.player.release_throw(game.aim_point)
		"abil":
			var ab = game.story.ability
			if ab and ab.kind == "sword": ab._sword_on()
			elif ab: ab.force_hold = true
			if ab: print("ABIL kind=", ab.kind, " usable=", ab.usable(), " mode=", game.mode, " ph=", game.story.phase, " cut=", game.story.cutscene, " frozen=", game.player.is_frozen(), " cd=", ab.cd)
			else: print("ABIL none")
		"abiloff":
			if game.story.ability: game.story.ability.force_hold = false
		"swing":
			if game.story.ability and game.story.ability.sword_on(): game.story.ability.swing()
		"give1":
			var st = game.story; st.game.player.position = st.pile.position + Vector3(0, 0, 2.0); st._take_gift()
			var r: Array = st._recipients(); st.game.player.position = r[0].position + Vector3(1.2, 0, 0); st._give_gift(r[0])
		"giftall":
			var st = game.story
			for u in st._recipients():
				if not st.gifted.has(u.get_instance_id()): st._take_gift(); st._give_gift(u)
		"hitboss": game._hit_unit(game.story.boss, game.player, game.story.boss.position + Vector3(0, 1.5, 0))
