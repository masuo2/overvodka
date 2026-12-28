// url("s2r://panorama/images/hud/voiceicon_regular_png.vtex")
// url("s2r://panorama/images/hud/voiceicon_mute_png.vtex")


let VoiceChat = FindDotaHudElement("VoiceChat")
const voiceTable = CustomNetTables.GetTableValue("voice_data", "ambient_noice_correction")
let ambient_noice_correction = (voiceTable && voiceTable.ambient_noice_correction ? voiceTable.ambient_noice_correction : -59) * -1
let last_game_time = Game.GetGameTime()
let last_counter = Game.GetConvarInt("voice_threshold")
let last_setver_counter = Game.GetConvarInt("voice_threshold")
let currentPercent = 0
let lastTransmitting = false
const VOICE_LOOP_INTERVAL = 0.05

function ScreemLoop() {
    let counter = Game.GetConvarFloat("voice_threshold")
    let portait = Players.GetLocalPlayerPortraitUnit()
    const isPrinceUlting = portait > -1 && HasModifier(portait, "modifier_prince_r")
    const isControllablePrince = isPrinceUlting && Entities.IsControllableByPlayer(portait, Players.GetLocalPlayer())

    if (!isPrinceUlting) {
        $.GetContextPanel().style.visibility = "collapse"
        $.GetContextPanel().style.opacity = "0"
        $.GetContextPanel().visible = false
    }
    else {
        $.GetContextPanel().style.visibility = "visible"
        $.GetContextPanel().style.opacity = "1"
        $.GetContextPanel().visible = true
        if (isControllablePrince) {
            let postition = GameUI.GetScreenWorldPosition( GameUI.GetCursorPosition() )
            if (postition) {
                let order = {
                    OrderType: dotaunitorder_t.DOTA_UNIT_ORDER_MOVE_TO_DIRECTION,
                    Position: postition,
                    QueueBehavior: OrderQueueBehavior_t.DOTA_ORDER_QUEUE_NEVER,
                    ShowEffects: false
                }
                Game.PrepareUnitOrders( order )
            }
        }
    }
    if (!VoiceChat) {
        VoiceChat = FindDotaHudElement("VoiceChat")
    }

    if (counter == -60 || counter == -59) {
        counter = last_counter
    }

    if (VoiceChat) {
        const isTransmitting = VoiceChat.BHasClass("Transmitting")
        let targetPercent = ambient_noice_correction > 0
            ? (counter + ambient_noice_correction) / ambient_noice_correction * 100
            : 0
        targetPercent = Math.max(0, Math.min(100, targetPercent))
    
        const accel = 0.12
        currentPercent += (targetPercent - currentPercent) * accel
        if (currentPercent < 0) {
            currentPercent = 0
        }
    
        if (isPrinceUlting) {
            $("#ChannelBarProgress_custom_container").style.clip = "rect( 0%," + Math.max(1, currentPercent.toFixed(2)) + "%, 100%, 0% )"
        }

        if (isPrinceUlting || isTransmitting || lastTransmitting || counter !== last_counter) {
            GameEvents.SendEventClientSide("event_update_loud", {
                "is_transmitting": isTransmitting,
                "voice_level": currentPercent * ambient_noice_correction
            })
        }
        lastTransmitting = isTransmitting

        if (last_setver_counter != counter && (last_game_time + VOICE_LOOP_INTERVAL) < Game.GetGameTime()) {
            last_game_time = Game.GetGameTime()
            last_setver_counter = counter
            GameEvents.SendCustomGameEventToServer("event_update_loud_server", {
                "voice_level": counter
            })
        }
        
        if (!Game.IsInToolsMode()) {
            VoiceChat.style.visibility = "collapse"
            VoiceChat.style.opacity = "0"
            VoiceChat.visible = false
        }
        
        last_counter = counter
    }

    $.Schedule(VOICE_LOOP_INTERVAL, ScreemLoop)
}

$.Schedule(VOICE_LOOP_INTERVAL, ScreemLoop)
