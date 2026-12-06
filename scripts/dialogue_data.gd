extends RefCounted

## 旁白 = 浅色系统说明；沟通 = 对方/你的正文。


static func intro_lines() -> PackedStringArray:
	return PackedStringArray([
		"意识在中继站里醒来。",
		"这里负责收发信号。其他的，暂时不清楚。",
		"可以外出探索、向外发信号；过一段时间还得回到站里。",
		"先检查沟通装置。",
	])


static func a_opening() -> Dictionary:
	return {
		"entries": [
			{"speaker": "未知信号", "color": Color(0.45, 0.95, 1.0), "text": "这里是文明 A。我们正陷入内战，能源也快见底。"},
			{"speaker": "未知信号", "color": Color(0.45, 0.95, 1.0), "text": "我们需要一颗愿意接收外来者的友好行星。如果你愿意帮我们转发这条求援信号，我们可以提供这边最新的技术作为回报。"},
		],
		"choices": [
			{"id": "a_relay", "text": "现在帮你们转发。"},
			{"id": "a_ask", "text": "先说清楚：谁在打？转到哪里？"},
			{"id": "a_later", "text": "现在不方便。我稍后再联系。"},
		],
	}


static func a_reply(choice_id: String) -> Dictionary:
	match choice_id:
		"a_relay":
			return {
				"player": "现在帮你们转发。",
				"alien": "收到。请在时间窗口内发出。我们会在原坐标等回音。",
				"aside": "当下不会马上有结果。",
				"choices": [],
				"done": true,
				"transmit": true,
				"reply_id": "relay",
			}
		"a_ask":
			return {
				"player": "先说清楚：谁在打？转到哪里？",
				"alien": "内战双方都是我们自己人。目标会落到任务屏。求援请原样转发，不要改写。",
				"aside": "",
				"choices": [
					{"id": "a_relay", "text": "明白了。现在转发。"},
					{"id": "a_later", "text": "还不够。我再观望。"},
				],
				"done": false,
				"transmit": false,
				"reply_id": "ask",
			}
		"a_later":
			return {
				"player": "现在不方便。我稍后再联系。",
				"alien": "……好。我们时间不多。回来的话，请尽快回复。",
				"aside": "当下不会马上有结果。",
				"choices": [],
				"done": true,
				"transmit": false,
				"reply_id": "later",
			}
		_:
			return {"player": "……", "alien": "静噪。", "aside": "", "choices": [], "done": true, "transmit": false, "reply_id": ""}


static func a_return(reply_id: String, transmitted: bool, lasered: bool, receiver: bool) -> Dictionary:
	if lasered:
		return {
			"entries": [
				{"speaker": "沟通装置", "color": Color(0.95, 0.85, 0.4), "text": "原坐标只有焦糊的电磁残渣。"},
				{"speaker": "沟通装置", "color": Color(0.95, 0.85, 0.4), "text": "文明 A 没有回应。此前开过激光。"},
			],
			"choices": [],
		}
	var entries: Array = []
	if reply_id == "relay" and transmitted:
		entries = [
			{"speaker": "未知信号", "color": Color(0.45, 0.95, 1.0), "text": "还是原来的音色。危机期间有别的文明趁虚而入。他们已经在另一颗行星安顿下来。"},
			{"speaker": "未知信号", "color": Color(0.45, 0.95, 1.0), "text": "他们知道有人试过帮忙，还是道了谢。"},
		]
	elif reply_id == "relay" and not transmitted:
		entries = [
			{"speaker": "未知信号", "color": Color(0.45, 0.95, 1.0), "text": "发射记录里没有求援被发出去。"},
			{"speaker": "未知信号", "color": Color(0.45, 0.95, 1.0), "text": "后来只剩一条警告：离这片区域远一点。"},
		]
	elif reply_id == "later":
		entries = [
			{"speaker": "未知信号", "color": Color(0.45, 0.95, 1.0), "text": "信号更急过一阵。对方说已经快没时间了。"},
			{"speaker": "未知信号", "color": Color(0.45, 0.95, 1.0), "text": "他们最终打赢了，但行星毁了。他们邀请重视和平的文明合作——当时没有转发。"},
		]
	else:
		entries = [
			{"speaker": "沟通装置", "color": Color(0.95, 0.85, 0.4), "text": "原坐标附近没有可解析的新信号。"},
		]
	if receiver:
		entries.append({
			"speaker": "信号接收器",
			"color": Color(0.7, 0.9, 0.5),
			"text": "站内放下的接收器录到求援残段，以及一段时间的静默。",
		})
	return {"entries": entries, "choices": []}


static func watcher_line(index: int) -> Dictionary:
	var lines := [
		"喂？有人吗。边境岗而已，没事干，别挂。",
		"我们这边流行过一种怪病，官方说是病毒，结果全民基因排成玉米那样——须子、节、还挺甜。扯淡吧。",
		"指挥官让我盯虫洞。虫洞又不眨眼。我就对着虚空说话，反正没人规定回信。",
		"有一回我把值班日志写成食谱。没人查。宇宙太大了，懒得较真。",
		"你要是还能听到……随便回一声也行。不回也行。我就是想确认这频道不是对着石头开的。",
	]
	var i := clampi(index, 0, lines.size() - 1)
	var last := i >= lines.size() - 1
	return {
		"entries": [
			{"speaker": "守望者", "color": Color(0.85, 0.7, 1.0), "text": lines[i]},
		],
		"choices": [{"id": "w_continue", "text": "继续"}] if not last else [{"id": "w_end_chat", "text": "继续"}],
		"last": last,
	}


static func watcher_offer_aside() -> String:
	return "可以去发射装置回信，也可以去任务屏放信号接收器，或者开激光。守望者不会立刻回话。"


static func watcher_return(lasered: bool, receiver: bool, transmitted: bool) -> Dictionary:
	if lasered:
		return {
			"entries": [
				{"speaker": "沟通装置", "color": Color(0.95, 0.85, 0.4), "text": "边境频道烧毁。没有守望者，也没有闲聊。"},
				{"speaker": "沟通装置", "color": Color(0.95, 0.85, 0.4), "text": "激光留下的只有一片干净的静音。"},
			],
			"choices": [],
		}
	if receiver:
		return {
			"entries": [
				{"speaker": "接收器回放", "color": Color(0.7, 0.9, 0.5), "year": "来自约 40 年前", "text": "还在抱怨玉米基因，问有没有回信。"},
				{"speaker": "接收器回放", "color": Color(0.7, 0.9, 0.5), "year": "来自约 180 年前", "text": "换了个嗓门。说上一任政府不许跟外星聊天，还是偷偷开着。"},
				{"speaker": "接收器回放", "color": Color(0.7, 0.9, 0.5), "year": "来自约 600 年前", "text": "说政变了，旧命令作废。奇怪为什么有人给永不回话的盒子发电。"},
				{"speaker": "接收器回放", "color": Color(0.7, 0.9, 0.5), "year": "来自约 2400 年前", "text": "声音发紧。说母星那边亮了一下，要回去查。之后只有电流声。"},
				{"kind": "aside", "text": "时间跳得很厉害。像是连着穿越了几百年、几千年。"},
			],
			"choices": [],
		}
	if transmitted:
		return {
			"entries": [
				{"speaker": "守望者", "color": Color(0.85, 0.7, 1.0), "year": "来自约 300 年前", "text": "录音库里有那么一截回信。后来换了好些人，没人删。"},
				{"speaker": "守望者", "color": Color(0.85, 0.7, 1.0), "year": "来自约 900 年前", "text": "不是同一个人了。但习惯还在：对着虚空说话。谢了。"},
				{"kind": "aside", "text": "时间跨度很大。回信被留了很久。"},
			],
			"choices": [],
		}
	return {
		"entries": [
			{"speaker": "沟通装置", "color": Color(0.95, 0.85, 0.4), "text": "原边境频道无应答。当时没有留下接收器，也没有发出回信。"},
		],
		"choices": [],
	}
