mcla_shorthand = {}

local MAX_MELEE_RANGE = tonumber(core.settings:get("mcl_melee_range")) or 3
local MAX_CREATIVE_MELEE_RANGE = tonumber(core.settings:get("mcl_melee_range_creative")) or 5

-- this should only be called inside of an `on_punched/on_rightclicked` callback.
-- the function assumes the `player` (puncher/rightclicker) is pointing at the target.
function mcla_shorthand.interaction_reaches_punched_object(player)
	if not player:is_player() then return true end
	local wielded = player:get_wielded_item():get_definition()
	local range = MAX_MELEE_RANGE
	if wielded and wielded.range then range = wielded.range end
	if mcl_gamemode.get_gamemode(player) == "creative" then range = MAX_CREATIVE_MELEE_RANGE end
	local eye_p = mcl_util.target_eye_pos(player)
	local ray_end = player:get_look_dir ()
		ray_end.x = ray_end.x * range + eye_p.x
		ray_end.y = ray_end.y * range + eye_p.y
		ray_end.z = ray_end.z * range + eye_p.z
	local raycast = core.raycast(
		eye_p,
		ray_end,
		true, true
	)

	for thing in raycast do
		if thing.type == "object"
				and thing.ref
				and vector.distance(eye_p, thing.intersection_point) <= range
				and not thing.ref:is_player()
				or thing.ref and thing.ref:is_player() and thing.ref ~= player then
			return true
		end
	end
	return false
end


local original_function = core.register_on_punchplayer

function core.register_on_punchplayer(func)
	original_function(function(player, hitter, time_from_last_punch, tool_capabilities, dir, damage)
		if not mcla_shorthand.interaction_reaches_punched_object(hitter) then return true end
		 return func(player, hitter, time_from_last_punch, tool_capabilities, dir, damage)
	end)
end

core.register_on_mods_loaded(function()
  local allents = core.registered_entities
  for name,def in pairs(allents) do
    if def.on_punch then
      local original_punch = def.on_punch
      core.registered_entities[name].on_punch = function(self, hitter, tflp, tool_capabilities, dir, damage)
        local is_player = hitter and hitter:is_player()
        local hitter_playername = is_player and hitter:get_player_name()
        if hitter_playername and hitter_playername ~= "" then
          if not mcla_shorthand.interaction_reaches_punched_object(hitter) then return end
        end
        original_punch(self, hitter, tflp, tool_capabilities, dir, damage)
      end
    end
  end
end)
