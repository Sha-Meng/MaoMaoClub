extends RefCounted
class_name WechatReplyGenerator

## 本地离线确定性角色回复生成器（v4）：
## 1. 常见玩法线索层（开张/无调酒猫/没桌、缺料、第五杯满堂彩、怎样试调、怎样上架）优先命中，按角色知情边界给出基于可见交互的真实简短线索；
## 2. 分句极性与对立方向辨析：按标点与转折词切分短句，隔离正面表扬分句与负面批评分句；精确区分太暗/太亮、太甜/太酸/太苦/太淡与泛评，不说反话，混合评价（如“酒好喝但灯太暗”）自然承接正面且绝不双重认错；
## 3. 日常微意图独立成池（问候、在干嘛、疲劳、夜宵、天气、谢谢、晚安、应和），任意随机种子下零串题；
## 4. 未知内容平实坦白、不嘲笑玩家，结合 4 条近期回复去重窗口避免机械复读；全程纯本地确定性、零副作用、零联网。

const POSITIVE_LITOTES: Array[String] = [
	"一点也不刺眼", "一点都不刺眼", "并不刺眼", "不算刺眼", "不刺眼", "没觉得刺眼",
	"一点也不晃眼", "一点都不晃眼", "并不晃眼", "不算晃眼", "不晃眼", "没觉得晃眼",
	"一点也不暗", "一点都不暗", "并不暗", "不算太暗", "不算暗", "不暗", "没觉得暗",
	"一点也不难看", "一点都不难看", "并不难看", "不算难看", "不难看", "没觉得难看",
	"一点也不难喝", "一点都不难喝", "并不难喝", "不算难喝", "不难喝", "没觉得难喝",
	"一点也不酸", "一点都不酸", "并不酸", "不算太酸", "不算酸",
	"一点也不甜", "并不腻", "不甜不腻", "不算太甜",
	"一点也不苦", "一点都不苦", "并不苦", "不算苦",
	"一点也不淡", "并不寡淡", "不算淡",
	"一点也不无聊", "一点都不无聊", "并不无聊", "不算无聊", "不无聊",
	"一点也不差", "一点都不差", "并不差", "不算差", "不差",
	"一点也不慢", "一点都不慢", "并不慢", "不算慢", "不慢",
	"还不赖", "不赖", "挺不错", "真不错", "还不错", "不错", "没毛病", "挑不出毛病"
]

const NON_TIRED_PHRASES: Array[String] = [
	"一点也不累", "一点都不累", "并不累", "不算太累", "不算累", "不累", "没觉得累", "一点也不困", "不困"
]

const A_NOT_A_QUESTIONS: Array[String] = [
	"好不好喝", "好不好看", "好不好", "行不行", "顺不顺口", "顺不顺眼",
	"舒不舒服", "喜不喜欢", "满不满意", "对不对味", "刺不刺眼", "晃不晃眼",
	"难不难喝", "难不难看", "亮不亮", "暗不暗", "甜不甜", "酸不酸", "苦不苦", "淡不淡", "腻不腻"
]

const DIRECT_NEGATIVE_WORDS: Array[String] = [
	"不好看", "难看", "刺眼", "晃眼", "扎眼", "光污染",
	"太亮", "偏亮", "好亮", "有点亮",
	"太暗", "偏暗", "好暗", "有点暗", "挺暗", "真暗", "昏暗", "黑乎乎", "看不清", "不够亮", "不太亮", "不怎么亮", "没那么亮",
	"太花哨",
	"难喝", "不好喝", "没味", "没酒味", "怪味", "寡淡", "像白水",
	"太淡", "偏淡", "好淡", "有点淡",
	"太甜", "偏甜", "好甜", "有点甜", "发甜", "甜腻", "发腻", "太腻", "有点腻", "好腻",
	"太酸", "偏酸", "好酸", "有点酸", "发酸", "酸得倒牙",
	"太苦", "偏苦", "好苦", "有点苦", "发苦", "太涩", "发涩", "有点涩", "太烈", "太冲", "呛嗓",
	"翻车", "太慢", "等半天", "没人理", "太贵", "差评",
	"不好", "不行", "糟糕", "无聊", "没意思", "差点意思", "差了点意思", "一般般",
	"烦人", "讨厌", "敷衍", "太吵", "槽点"
]

const NEGATION_PREFIXES: Array[String] = [
	"不太", "不怎么", "不算", "算不上", "谈不上", "没那么", "没多",
	"一点也不", "一点都不", "并不", "真不", "没觉得", "不够"
]

const POSITIVE_EVAL_TARGETS: Array[String] = [
	"好喝", "好看", "顺口", "顺眼", "舒服", "喜欢", "满意", "有意思", "对味", "合口味", "耐看", "好", "行"
]

const BARE_NOT_TARGETS: Array[String] = [
	"不顺口", "不顺眼", "不对味", "不合口", "不舒服", "不满意", "不喜欢"
]

const POSITIVE_CLAUSE_WORDS: Array[String] = [
	"好喝", "好看", "顺口", "顺眼", "好闻", "真香", "挺香", "很香", "舒服", "喜欢",
	"讨喜", "耐看", "漂亮", "精致", "带劲", "真棒", "很棒", "挺好", "真好", "很好", "还行", "挺行"
]

const DRINK_SUBJECT_WORDS: Array[String] = [
	"酒", "这杯", "那杯", "杯", "喝", "味", "口感", "顺口", "酸", "甜", "苦", "涩", "淡", "腻", "烈", "冲",
	"冰", "柠檬", "青柠", "糖浆", "薄荷", "麦", "拉格", "配方"
]

const LIGHT_SUBJECT_WORDS: Array[String] = [
	"招牌", "灯", "霓虹", "像素", "亮", "暗", "刺眼", "晃眼", "扎眼", "光", "窗", "装修", "烛"
]

const VISUAL_APPEARANCE_WORDS: Array[String] = ["好看", "顺眼", "耐看", "配色"]

const CLAUSE_PUNCTS: Array[String] = ["，", ",", "。", "；", ";", "！", "!", "？", "?", "\n"]
const CLAUSE_CONJUNCTIONS: Array[String] = ["但是", "不过", "只是", "就是", "可是", "然而", "但", "却"]
const PROTECTED_CONJ_COMPOUNDS: Array[Array] = [
	["冷却", "__COOL__"],
	["退却", "__RETREAT__"],
	["忘却", "__FORGET__"],
	["推却", "__DECLINE__"],
	["了却", "__SETTLE__"],
	["但愿", "__WISH__"],
	["不但", "__NOTONLY__"],
]

const GREETING_WORDS: Array[String] = [
	"你好", "您好", "嗨", "哈喽", "hello", "hi", "hey",
	"早安", "早上好", "中午好", "下午好", "晚上好", "在吗", "在不在"
]

const QUESTION_WORDS: Array[String] = [
	"?", "？", "吗", "呢", "怎么", "为什么", "为何", "怎样", "要不要", "能不能", "好不好", "什么", "哪款", "哪个"
]


func generate_reply(
	contact: WechatContactDefinition,
	player_text: String,
	seed: int,
	message_sequence: int,
	recent_replies: PackedStringArray = PackedStringArray(),
	recent_player_texts: PackedStringArray = PackedStringArray()
) -> String:
	if contact == null:
		return ""
	var cleaned := player_text.replace("\u3000", " ").strip_edges()
	if cleaned.is_empty():
		return ""

	var lowered := cleaned.to_lower()
	var prev_clean := ""
	if not recent_player_texts.is_empty():
		prev_clean = recent_player_texts[0].replace("\u3000", " ").strip_edges().to_lower()

	var matched_legacy_topic := _matched_topic(contact, cleaned)
	var pool := contact.general_replies
	var bucket_salt: int = 11
	var mixed_prefix: String = ""

	# 第 1 层：明确玩法线索意图优先（避免“没有调酒猫/材料不够/定稿没卖”落入空泛闲聊或被误判为差评）
	var clue_match := _match_best_topic_bucket(contact, lowered, true)
	var clue_replies := clue_match["replies"] as PackedStringArray
	if not clue_replies.is_empty():
		var clue_id := str(clue_match["topic_id"])
		var clue_followups := clue_match["followup_replies"] as PackedStringArray
		if prev_clean == lowered and not clue_followups.is_empty():
			pool = clue_followups
			bucket_salt = 31 + abs(clue_id.hash()) % 997
		else:
			pool = clue_replies
			bucket_salt = 23 + abs(clue_id.hash()) % 9973
	else:
		# 第 2 层：分句极性与对立方向精确辨析（隔离混合评价中的正面分句，杜绝双重认错与说反话）
		var clause_report := _analyze_clauses(lowered)
		if bool(clause_report["has_negative"]):
			var neg_context := str(clause_report["non_positive_text"])
			var neg_match := _match_best_negative_bucket(contact, neg_context)
			var neg_pool := neg_match["replies"] as PackedStringArray
			var target_id := str(neg_match["target_id"])
			if not neg_pool.is_empty():
				pool = neg_pool
				bucket_salt = 19 + abs(target_id.hash()) % 991
			elif not contact.negative_replies.is_empty():
				pool = contact.negative_replies
				bucket_salt = 19
			mixed_prefix = _resolve_mixed_praise_prefix(contact, clause_report, target_id)
		else:
			# 第 3 层：单一职责日常社交与店内话题意图（跨随机种子零串题）
			var topic_scan_text := _strip_phrases(lowered, NON_TIRED_PHRASES)
			var bucket_result := _match_best_topic_bucket(contact, topic_scan_text, false)
			var cur_topic_id := str(bucket_result["topic_id"])
			var topic_replies := bucket_result["replies"] as PackedStringArray

			var is_bar_topic_repeat := false
			if not prev_clean.is_empty() and not cur_topic_id.is_empty() and not cur_topic_id.begins_with("casual_"):
				var prev_clause := _analyze_clauses(prev_clean)
				if not bool(prev_clause["has_negative"]):
					if prev_clean == lowered:
						is_bar_topic_repeat = true
					else:
						var prev_bucket := _match_best_topic_bucket(contact, _strip_phrases(prev_clean, NON_TIRED_PHRASES), false)
						if str(prev_bucket["topic_id"]) == cur_topic_id:
							is_bar_topic_repeat = true

			var followups := bucket_result.get("followup_replies", PackedStringArray()) as PackedStringArray
			if is_bar_topic_repeat and not followups.is_empty():
				pool = followups
				bucket_salt = 37 + abs(cur_topic_id.hash()) % 997
			elif is_bar_topic_repeat and not contact.repeat_replies.is_empty():
				pool = contact.repeat_replies
				bucket_salt = 43
			elif not topic_replies.is_empty():
				pool = topic_replies
				bucket_salt = abs(cur_topic_id.hash()) % 9973 + 29
			elif not matched_legacy_topic.is_empty():
				pool = contact.interest_replies
				bucket_salt = 53
			elif _contains_any(lowered, GREETING_WORDS):
				pool = contact.greeting_replies
				bucket_salt = 71
			elif _contains_any(cleaned, QUESTION_WORDS):
				pool = contact.question_replies
				bucket_salt = 89
			elif not prev_clean.is_empty() and prev_clean == lowered and not contact.repeat_replies.is_empty():
				pool = contact.repeat_replies
				bucket_salt = 97

	if pool.is_empty():
		return ""

	var contact_hash: int = abs(String(contact.contact_id).hash())
	var seed_mix: int = abs(("seed_%d" % seed).hash())
	var raw_hash: int = abs(seed_mix + message_sequence * 104729 + contact_hash + bucket_salt * 7919 + abs(lowered.hash()) % 1021)
	var start_idx: int = raw_hash % pool.size()
	var chosen_idx: int = start_idx

	if pool.size() > 1 and not recent_replies.is_empty():
		for offset: int in range(pool.size()):
			var candidate_idx: int = (start_idx + offset) % pool.size()
			var candidate_line: String = _compose_final_line(mixed_prefix, _substitute_topic(pool[candidate_idx], contact, matched_legacy_topic))
			if not _is_recent_duplicate(candidate_line, recent_replies):
				chosen_idx = candidate_idx
				break

	var reply := _compose_final_line(mixed_prefix, _substitute_topic(pool[chosen_idx], contact, matched_legacy_topic))
	if contact.topic_buckets.is_empty() and not contact.catchphrases.is_empty() and message_sequence % 3 == 2:
		reply = "%s %s" % [reply, contact.catchphrases[message_sequence % contact.catchphrases.size()]]
	return reply.strip_edges()


func _compose_final_line(prefix: String, body: String) -> String:
	if prefix.is_empty():
		return body.strip_edges()
	return (prefix + body).strip_edges()


func _analyze_clauses(lowered_text: String) -> Dictionary:
	var clauses := _split_clauses(lowered_text)
	var has_negative := false
	var non_positive_parts := PackedStringArray()
	var praised_subjects: Dictionary = {}
	var criticized_subjects: Dictionary = {}

	for raw_clause: String in clauses:
		var clause := raw_clause.strip_edges()
		if clause.is_empty():
			continue
		var had_litotes := _contains_any(clause, POSITIVE_LITOTES)
		var masked := _strip_phrases(_strip_phrases(clause, POSITIVE_LITOTES), A_NOT_A_QUESTIONS)
		var is_neg := _is_negative_polarity(masked)
		var is_pos := (not is_neg) and (had_litotes or _contains_any(masked, POSITIVE_CLAUSE_WORDS))
		var subjects := _detect_clause_subjects(clause)

		if is_neg:
			has_negative = true
			non_positive_parts.append(masked)
			for subj: String in subjects:
				criticized_subjects[subj] = true
		elif is_pos:
			for subj: String in subjects:
				praised_subjects[subj] = true
			# 若整句无显式主语词但含“好喝/顺口”或“好看/顺眼”，已在 SUBJECT_WORDS 中归属对应域
		else:
			non_positive_parts.append(masked)

	var fallback_masked := _strip_phrases(_strip_phrases(lowered_text, POSITIVE_LITOTES), A_NOT_A_QUESTIONS)
	return {
		"has_negative": has_negative,
		"non_positive_text": " ".join(non_positive_parts) if not non_positive_parts.is_empty() else fallback_masked,
		"praised_subjects": praised_subjects,
		"criticized_subjects": criticized_subjects,
	}


func _resolve_mixed_praise_prefix(contact: WechatContactDefinition, clause_report: Dictionary, neg_target_id: String) -> String:
	if contact.mixed_praise_prefixes.is_empty():
		return ""
	var praised: Dictionary = clause_report["praised_subjects"]
	var criticized: Dictionary = clause_report["criticized_subjects"]
	if praised.has("drink") and not criticized.has("drink") and not neg_target_id.begins_with("drink"):
		return str(contact.mixed_praise_prefixes.get("drink", ""))
	if praised.has("light") and not criticized.has("light") and not neg_target_id.begins_with("light") and not neg_target_id.contains("light"):
		return str(contact.mixed_praise_prefixes.get("light", ""))
	return ""


func _split_clauses(text: String) -> PackedStringArray:
	var work := text
	for pair: Array in PROTECTED_CONJ_COMPOUNDS:
		work = work.replace(str(pair[0]), str(pair[1]))
	for punct: String in CLAUSE_PUNCTS:
		work = work.replace(punct, "\n")
	for conj: String in CLAUSE_CONJUNCTIONS:
		work = work.replace(conj, "\n")
	for pair: Array in PROTECTED_CONJ_COMPOUNDS:
		work = work.replace(str(pair[1]), str(pair[0]))
	var out := PackedStringArray()
	for part: String in work.split("\n", false):
		var trimmed := part.strip_edges()
		if not trimmed.is_empty():
			out.append(trimmed)
	if out.is_empty() and not text.strip_edges().is_empty():
		out.append(text.strip_edges())
	return out


func _detect_clause_subjects(clause: String) -> Array[String]:
	var subjects: Array[String] = []
	var has_drink := _contains_any(clause, DRINK_SUBJECT_WORDS)
	var has_light := _contains_any(clause, LIGHT_SUBJECT_WORDS) or (not has_drink and _contains_any(clause, VISUAL_APPEARANCE_WORDS))
	if has_drink:
		subjects.append("drink")
	if has_light:
		subjects.append("light")
	return subjects


func _strip_phrases(text: String, phrases: Array[String]) -> String:
	var result := text
	for phrase: String in phrases:
		if not phrase.is_empty() and result.contains(phrase):
			result = result.replace(phrase, " ")
	return result


func _is_negative_polarity(polarity_text: String) -> bool:
	if _contains_any(polarity_text, DIRECT_NEGATIVE_WORDS):
		return true
	for bare_neg: String in BARE_NOT_TARGETS:
		if polarity_text.contains(bare_neg) and not polarity_text.contains("谁" + bare_neg) and not polarity_text.contains("不得不"):
			return true
	for prefix: String in NEGATION_PREFIXES:
		var pos := polarity_text.find(prefix)
		while pos != -1:
			var tail := polarity_text.substr(pos + prefix.length(), 6)
			for target: String in POSITIVE_EVAL_TARGETS:
				if tail.begins_with(target) or tail.begins_with("太" + target) or tail.begins_with("很" + target):
					return true
			pos = polarity_text.find(prefix, pos + prefix.length())
	return false


func _match_best_negative_bucket(contact: WechatContactDefinition, polarity_text: String) -> Dictionary:
	var best_score: int = 0
	var best_target: String = ""
	var best_replies := PackedStringArray()
	for bucket: Dictionary in contact.negative_buckets:
		var keywords := PackedStringArray(bucket.get("keywords", []))
		var secondary := PackedStringArray(bucket.get("secondary_keywords", []))
		var replies := PackedStringArray(bucket.get("replies", []))
		if keywords.is_empty() or replies.is_empty():
			continue
		var primary_hits: int = _keyword_score(polarity_text, keywords)
		if primary_hits <= 0:
			continue
		var priority_bonus: int = int(bucket.get("priority", 0))
		var score: int = primary_hits + priority_bonus
		if not secondary.is_empty():
			var secondary_hits: int = _keyword_score(polarity_text, secondary)
			if secondary_hits <= 0:
				continue
			score = 24 + primary_hits + secondary_hits + priority_bonus
		if score > best_score:
			best_score = score
			best_target = str(bucket.get("target_id", "general"))
			best_replies = replies
	return {
		"score": best_score,
		"target_id": best_target,
		"replies": best_replies,
	}


func _match_best_topic_bucket(contact: WechatContactDefinition, lowered_text: String, want_clues: bool) -> Dictionary:
	var best_score: int = 0
	var best_id: String = ""
	var best_replies := PackedStringArray()
	var best_followups := PackedStringArray()
	for bucket: Dictionary in contact.topic_buckets:
		var is_clue := bool(bucket.get("is_clue", false))
		if is_clue != want_clues:
			continue
		var keywords := PackedStringArray(bucket.get("keywords", []))
		var replies := PackedStringArray(bucket.get("replies", []))
		if keywords.is_empty() or replies.is_empty():
			continue
		var hit_score: int = _keyword_score(lowered_text, keywords)
		if hit_score <= 0:
			continue
		var priority_bonus: int = int(bucket.get("priority", 0))
		var total_score: int = hit_score + priority_bonus
		if total_score > best_score:
			best_score = total_score
			best_id = str(bucket.get("topic_id", "topic"))
			best_replies = replies
			best_followups = PackedStringArray(bucket.get("followup_replies", []))
	return {
		"score": best_score,
		"topic_id": best_id,
		"replies": best_replies,
		"followup_replies": best_followups,
	}


func _keyword_score(text: String, keywords: PackedStringArray) -> int:
	var score: int = 0
	for kw: String in keywords:
		var needle := kw.strip_edges().to_lower()
		if needle.is_empty():
			continue
		if text.contains(needle):
			if needle.length() >= 4:
				score += 6
			elif needle.length() >= 2:
				score += 4
			else:
				score += 2
	return score


func _substitute_topic(raw_reply: String, contact: WechatContactDefinition, matched_topic: String) -> String:
	var fallback_topic := contact.interests[0] if not contact.interests.is_empty() else "这件事"
	return raw_reply.replace("{topic}", matched_topic if not matched_topic.is_empty() else fallback_topic).strip_edges()


func _is_recent_duplicate(candidate: String, recent_replies: PackedStringArray) -> bool:
	var limit: int = mini(4, recent_replies.size())
	for i: int in range(limit):
		if recent_replies[i].strip_edges() == candidate:
			return true
	return false


func _matched_topic(contact: WechatContactDefinition, text: String) -> String:
	for topic: String in contact.interests:
		if not topic.is_empty() and text.contains(topic):
			return topic
	for hobby: String in contact.hobbies:
		if not hobby.is_empty() and text.contains(hobby):
			return hobby
	return ""


func _contains_any(text: String, needles: Array) -> bool:
	for needle: Variant in needles:
		var s := String(needle)
		if not s.is_empty() and text.contains(s):
			return true
	return false
