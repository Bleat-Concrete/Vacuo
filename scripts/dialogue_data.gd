extends RefCounted

## Aside = light system notes; dialogue = contact / player body text.


static func intro_lines() -> PackedStringArray:
	return PackedStringArray([
		"Awareness wakes inside the relay station.",
		"This place sends and receives signals. Beyond that, little is clear.",
		"You can leave to explore, transmit outward, and later return to the station.",
		"Check the communicator first.",
	])


static func a_opening() -> Dictionary:
	return {
		"entries": [
			{"speaker": "Unknown signal", "color": Color(0.45, 0.95, 1.0), "text": "This is Civilization A. We are deep in civil war, and our energy is nearly gone."},
			{"speaker": "Unknown signal", "color": Color(0.45, 0.95, 1.0), "text": "We need a friendly planet willing to take outsiders. If you forward this distress call, we can offer our latest technology in return."},
		],
		"choices": [
			{"id": "a_relay", "text": "I'll forward it now."},
			{"id": "a_ask", "text": "Who is fighting? Where should it go?"},
			{"id": "a_later", "text": "Not now. I'll contact you later."},
		],
	}


static func a_reply(choice_id: String) -> Dictionary:
	match choice_id:
		"a_relay":
			return {
				"player": "I'll forward it now.",
				"alien": "Received. Transmit within the window. We will wait for a reply at the original coordinates.",
				"aside": "There will be no immediate result.",
				"choices": [],
				"done": true,
				"transmit": true,
				"reply_id": "relay",
			}
		"a_ask":
			return {
				"player": "Who is fighting? Where should it go?",
				"alien": "Both sides are our own people. The destination will appear on the mission screen. Forward the distress call unchanged.",
				"aside": "",
				"choices": [
					{"id": "a_relay", "text": "Understood. Forwarding now."},
					{"id": "a_later", "text": "Not enough. I'll wait and watch."},
				],
				"done": false,
				"transmit": false,
				"reply_id": "ask",
			}
		"a_later":
			return {
				"player": "Not now. I'll contact you later.",
				"alien": "...Fine. We are short on time. If you return, reply soon.",
				"aside": "There will be no immediate result.",
				"choices": [],
				"done": true,
				"transmit": false,
				"reply_id": "later",
			}
		_:
			return {"player": "...", "alien": "Static.", "aside": "", "choices": [], "done": true, "transmit": false, "reply_id": ""}


static func a_return(reply_id: String, transmitted: bool, lasered: bool, receiver: bool) -> Dictionary:
	if lasered:
		return {
			"entries": [
				{"speaker": "Communicator", "color": Color(0.95, 0.85, 0.4), "text": "Only scorched EM residue at the original coordinates."},
				{"speaker": "Communicator", "color": Color(0.95, 0.85, 0.4), "text": "Civilization A does not answer. A laser was fired earlier."},
			],
			"choices": [],
		}
	var entries: Array = []
	if reply_id == "relay" and transmitted:
		entries = [
			{"speaker": "Unknown signal", "color": Color(0.45, 0.95, 1.0), "text": "Same voice. During the crisis another civilization moved in. They have settled on a different planet."},
			{"speaker": "Unknown signal", "color": Color(0.45, 0.95, 1.0), "text": "They know someone tried to help. They still said thank you."},
		]
	elif reply_id == "relay" and not transmitted:
		entries = [
			{"speaker": "Unknown signal", "color": Color(0.45, 0.95, 1.0), "text": "No record of the distress call being sent."},
			{"speaker": "Unknown signal", "color": Color(0.45, 0.95, 1.0), "text": "Later there was only a warning: stay clear of this region."},
		]
	elif reply_id == "later":
		entries = [
			{"speaker": "Unknown signal", "color": Color(0.45, 0.95, 1.0), "text": "The signal grew more urgent for a while. They said they were almost out of time."},
			{"speaker": "Unknown signal", "color": Color(0.45, 0.95, 1.0), "text": "They won in the end, but the planet was ruined. They invited peace-minded civilizations to cooperate — the call was never forwarded then."},
		]
	else:
		entries = [
			{"speaker": "Communicator", "color": Color(0.95, 0.85, 0.4), "text": "No readable new signal near the original coordinates."},
		]
	if receiver:
		entries.append({
			"speaker": "Signal receiver",
			"color": Color(0.7, 0.9, 0.5),
			"text": "The receiver left at the station caught distress fragments, then a stretch of silence.",
		})
	return {"entries": entries, "choices": []}


static func watcher_line(index: int) -> Dictionary:
	var lines := [
		"Hello? Anyone there. Just a border post. Bored. Don't hang up.",
		"We had a weird plague. Officials said virus. Then everyone's genes went corn-shaped — tassels, joints, weirdly sweet. Ridiculous.",
		"Commander told me to watch the wormhole. Wormholes don't blink. So I talk into the void. No rule says anyone has to answer.",
		"Once I wrote the duty log as a recipe. Nobody checked. Space is too big to care.",
		"If you can still hear this... a reply would be nice. Or not. I just want to know this channel isn't aimed at a rock.",
	]
	var i := clampi(index, 0, lines.size() - 1)
	var last := i >= lines.size() - 1
	return {
		"entries": [
			{"speaker": "Watcher", "color": Color(0.85, 0.7, 1.0), "text": lines[i]},
		],
		"choices": [{"id": "w_continue", "text": "Continue"}] if not last else [{"id": "w_end_chat", "text": "Continue"}],
		"last": last,
	}


static func watcher_offer_aside() -> String:
	return "You can reply from the transmitter, place a signal receiver on the mission screen, or fire the laser. The Watcher will not answer right away."


static func watcher_return(lasered: bool, receiver: bool, transmitted: bool) -> Dictionary:
	if lasered:
		return {
			"entries": [
				{"speaker": "Communicator", "color": Color(0.95, 0.85, 0.4), "text": "Border channel burned out. No Watcher. No chatter."},
				{"speaker": "Communicator", "color": Color(0.95, 0.85, 0.4), "text": "The laser left only clean silence."},
			],
			"choices": [],
		}
	if receiver:
		return {
			"entries": [
				{"speaker": "Receiver playback", "color": Color(0.7, 0.9, 0.5), "year": "from ~40 years ago", "text": "Still complaining about corn genes, asking if anyone replied."},
				{"speaker": "Receiver playback", "color": Color(0.7, 0.9, 0.5), "year": "from ~180 years ago", "text": "Different voice. Says the last government banned alien chats, but someone kept the channel open."},
				{"speaker": "Receiver playback", "color": Color(0.7, 0.9, 0.5), "year": "from ~600 years ago", "text": "Says there was a coup; old orders are void. Wonders why anyone powers a box that never answers."},
				{"speaker": "Receiver playback", "color": Color(0.7, 0.9, 0.5), "year": "from ~2400 years ago", "text": "Voice tight. Says the home star flared — going back to check. After that, only current."},
				{"kind": "aside", "text": "Time jumps hard. Like crossing centuries, then millennia."},
			],
			"choices": [],
		}
	if transmitted:
		return {
			"entries": [
				{"speaker": "Watcher", "color": Color(0.85, 0.7, 1.0), "year": "from ~300 years ago", "text": "There's a scrap of reply in the archive. People changed; nobody deleted it."},
				{"speaker": "Watcher", "color": Color(0.85, 0.7, 1.0), "year": "from ~900 years ago", "text": "Not the same person anymore. But the habit stayed: talking into the void. Thanks."},
				{"kind": "aside", "text": "Huge time span. The reply sat a long time."},
			],
			"choices": [],
		}
	return {
		"entries": [
			{"speaker": "Communicator", "color": Color(0.95, 0.85, 0.4), "text": "No answer on the old border channel. No receiver left behind, and no reply was sent."},
		],
		"choices": [],
	}
