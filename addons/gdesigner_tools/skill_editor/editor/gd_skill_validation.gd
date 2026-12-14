@tool
class_name GDSkillValidation
extends RefCounted

## 技能资产静态校验（SkillAssetValidator）。

class SkillValidationIssue extends RefCounted:
	var code: String = ""
	var detail: String = ""
	## 出问题的位置 [组, 轨道, 片段]，可以只有前缀；空表示整个技能。
	var path: PackedInt32Array = PackedInt32Array()

	func _init(p_code: String = "", p_detail: String = "", p_path: PackedInt32Array = PackedInt32Array()) -> void:
		code = p_code
		detail = p_detail
		path = p_path

	func format_issue() -> String:
		return code if detail.is_empty() else "%s — %s" % [code, detail]


class SkillAssetValidator extends RefCounted:
	static func validate(so: GDSkillRes, known_skills: Array = []) -> Array[SkillValidationIssue]:
		var issues: Array[SkillValidationIssue] = []
		if so == null:
			issues.append(SkillValidationIssue.new("skill-null", "未提供 SkillSO"))
			return issues

		if not GDSkillTypes.SkillIdentity.is_valid_name(so.skill_name):
			issues.append(SkillValidationIssue.new("skill-name-missing", so.resource_name))
		elif so.skill_id < 0:
			issues.append(SkillValidationIssue.new("skill-id-invalid", str(so.skill_id)))
		elif not so.resource_path.is_empty():
			var file_name := so.resource_path.get_file().get_basename()
			if so.unique_name != file_name:
				issues.append(SkillValidationIssue.new("skill-id-mismatch", "%s != %s" % [so.unique_name, file_name]))
		for other in known_skills:
			if other is GDSkillRes and other != so and other.unique_name == so.unique_name:
				issues.append(SkillValidationIssue.new("skill.identity.conflict", so.unique_name))
				break
		if so.cost == null or not is_finite(so.cost.amount) or so.cost.amount < 0.0:
			issues.append(SkillValidationIssue.new("cost-invalid", "消耗数值必须是有限的非负数"))
		elif so.cost.has_cost and not bool(GDSkillTypes.try_map_attribute_name(so.cost.attribute_name).get("ok", false)):
			issues.append(SkillValidationIssue.new("cost-attribute-unknown", so.cost.attribute_name))
		if so.cooldown == null or not is_finite(so.cooldown.duration_seconds) or so.cooldown.duration_seconds < 0.0:
			issues.append(SkillValidationIssue.new("cooldown-invalid", "冷却时长必须是有限的非负数"))

		if so.groups.is_empty():
			issues.append(SkillValidationIssue.new("no-groups", so.unique_name))

		var group_names: Dictionary = {}
		var max_end_ms := 0
		for g in range(so.groups.size()):
			var group = so.groups[g]
			if group == null:
				issues.append(SkillValidationIssue.new("group-missing", str(g)))
				continue
			if group.group_name.is_empty():
				issues.append(SkillValidationIssue.new("group-name-missing", str(g), PackedInt32Array([g])))
			elif group_names.has(group.group_name):
				issues.append(SkillValidationIssue.new("group-name-duplicate", group.group_name, PackedInt32Array([g])))
			else:
				group_names[group.group_name] = true

			for t in range(group.tracks.size()):
				var track = group.tracks[t]
				if track == null:
					continue
				for c in range(track.clips.size()):
					var clip = track.clips[c]
					if clip == null:
						issues.append(SkillValidationIssue.new("clip-missing", group.group_name, PackedInt32Array([g, t, c])))
						continue
					max_end_ms = maxi(max_end_ms, clip.start_ms + maxi(0, clip.duration_ms))
					_add_missing_ref(issues, group.group_name, clip, PackedInt32Array([g, t, c]))

		if so.duration_ms < max_end_ms:
			issues.append(SkillValidationIssue.new("duration-too-short", "%d < %d" % [so.duration_ms, max_end_ms]))

		_add_null_tag_issues(issues, so.required_tags, "requiredTags")
		_add_null_tag_issues(issues, so.blocked_tags, "blockedTags")
		return issues

	static func _add_missing_ref(issues: Array[SkillValidationIssue], group_name: String, clip: GDSkillClips.SkillClip, at: PackedInt32Array = PackedInt32Array()) -> void:
		var short_name := clip.get_clip_short_name()
		if clip is GDSkillClips.ApplyEffectClip and (clip as GDSkillClips.ApplyEffectClip).effect == null:
			issues.append(SkillValidationIssue.new("ref-missing", "%s.%s.effect" % [group_name, short_name], at))
		elif clip is GDSkillClips.SpawnProjectileClip and (clip as GDSkillClips.SpawnProjectileClip).prefab == null:
			issues.append(SkillValidationIssue.new("ref-missing", "%s.%s.prefab" % [group_name, short_name], at))

	static func _add_null_tag_issues(issues: Array[SkillValidationIssue], tags: Array, field_name: String) -> void:
		for i in range(tags.size()):
			if not tags[i] is GDGameplayTagRes or tags[i].tag_name.strip_edges().is_empty():
				issues.append(SkillValidationIssue.new("ref-missing", "%s[%d]" % [field_name, i]))
