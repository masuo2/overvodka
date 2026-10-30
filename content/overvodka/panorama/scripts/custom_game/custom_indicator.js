"use strict";

const BEHAVIOR_EVENT_START = 0;
const BEHAVIOR_EVENT_UPDATE = 1;
const BEHAVIOR_EVENT_END = 2;

let nextQQEHeartbeat = 0;
let last_state = null;
let qqeTargets = null;

GameEvents.Subscribe("dvoreckov_qqe_indicator_targets", (data) => { qqeTargets = data; });

function FindQQETarget(ability, position) {
	if (!qqeTargets || qqeTargets.ability !== ability) return -1;
	let target = -1;
	let distance = qqeTargets.radius * qqeTargets.radius;
	for (const index of Object.values(qqeTargets.targets || {})) {
		if (!Entities.IsValidEntity(index) || !Entities.IsAlive(index)) continue;
		const origin = Entities.GetAbsOrigin(index);
		if (!origin) continue;
		const dx = origin[0] - position[0], dy = origin[1] - position[1];
		const current = dx * dx + dy * dy;
		if (current <= distance && (target === -1 || current < distance)) {
			target = index;
			distance = current;
		}
	}
	return target;
}

function FireBehaviorEvent(event, state) {
	const position = state.position;
	GameEvents.SendEventClientSide("custom_indicator", {
		ability: state.ability,
		behavior: state.behavior,
		event: event,
		unit: state.unit,
		worldX: position[0],
		worldY: position[1],
		worldZ: position[2],
	});
	if (state.isQQE && (event !== BEHAVIOR_EVENT_UPDATE || Game.GetGameTime() >= nextQQEHeartbeat)) {
		if (event !== BEHAVIOR_EVENT_UPDATE) qqeTargets = null;
		GameEvents.SendCustomGameEventToServer("dvoreckov_qqe_indicator", {
			ability: state.ability,
			event: event,
		});
		nextQQEHeartbeat = Game.GetGameTime() + 0.5;
	}
}

function UpdateMousePosition() {
	const ended = !$.GetContextPanel().IsValid()
		|| Game.GameStateIs(DOTA_GameState.DOTA_GAMERULES_STATE_POST_GAME);
	const behavior = GameUI.GetClickBehaviors();
	const ability = Abilities.GetLocalPlayerActiveAbility();
	let current_state = null;
	if (!ended && ability !== -1 && Entities.IsValidEntity(ability)
		&& (behavior === CLICK_BEHAVIORS.DOTA_CLICK_BEHAVIOR_CAST
			|| behavior === CLICK_BEHAVIORS.DOTA_CLICK_BEHAVIOR_VECTOR_CAST)) {
		const cursor = GameUI.GetCursorPosition();
		const worldPosition = GameUI.GetScreenWorldPosition(cursor);
		const position = worldPosition && worldPosition.every(Number.isFinite) ? worldPosition
			: last_state && last_state.ability === ability && last_state.behavior === behavior ? last_state.position : null;
		const caster = Abilities.GetCaster(ability);
		if (position && position.every(Number.isFinite) && Entities.IsValidEntity(caster)
			&& Entities.IsAlive(caster) && !Abilities.IsHidden(ability)) {
			const isQQE = Abilities.GetAbilityName(ability) === "dvoreckov_qqe";
			current_state = {
				ability: ability,
				behavior: behavior,
				position: position,
				unit: isQQE ? FindQQETarget(ability, position) : GameUI.FindScreenEntities(cursor)[0]?.entityIndex,
				isQQE: isQQE,
			};
		}
	}

	const changed = !last_state || !current_state || last_state.ability !== current_state.ability
		|| last_state.behavior !== current_state.behavior;
	if (last_state && changed) FireBehaviorEvent(BEHAVIOR_EVENT_END, last_state);
	if (current_state) FireBehaviorEvent(changed ? BEHAVIOR_EVENT_START : BEHAVIOR_EVENT_UPDATE, current_state);
	last_state = current_state;
	if (!ended) $.Schedule(0.01, UpdateMousePosition);
}

UpdateMousePosition();
