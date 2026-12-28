const DeathHintRoot = $.GetContextPanel();
const DEATH_HINT_TEST_STEAM_IDS = {
    "1362960359": true,
};
const DEATH_HINT_TEXT_TOKENS = {
    1: "#Death_Hint_Text_1",
    2: "#Death_Hint_Text_2",
    3: "#Death_Hint_Text_3",
    4: "#Death_Hint_Text_4",
};
const DEATH_HINT_MAX_INDEX = 4;

let DeathHintDialog = null;
let DeathHintText = null;
let DeathHintAnimationToken = 0;
let DeathHintLastAlive = null;
let DeathHintLastShownIndex = 0;
let DeathHintLastServerEventAt = -10000;

function EnsureDeathHintPanels() {
    if (DeathHintDialog && DeathHintDialog.IsValid && DeathHintDialog.IsValid() &&
        DeathHintText && DeathHintText.IsValid && DeathHintText.IsValid()) {
        return true;
    }

    DeathHintDialog = DeathHintRoot.FindChildTraverse("DeathHintDialog");
    DeathHintText = DeathHintRoot.FindChildTraverse("DeathHintText");
    return !!(DeathHintDialog && DeathHintText);
}

function ShouldShowDeathHintForPlayer() {
    if (GameUI.CustomUIConfig().hero_pick_hint_eligible === true) {
        return true;
    }

    const localPlayerID = Players.GetLocalPlayer();
    const steamData = CustomNetTables.GetTableValue("players", `player_${localPlayerID}_steamid`);
    const steamID = steamData ? String(steamData.steamid || "") : "";
    if (DEATH_HINT_TEST_STEAM_IDS[steamID]) {
        return true;
    }

    const playerProfile = CustomNetTables.GetTableValue("players", `player_${localPlayerID}`);
    return !!(playerProfile && Number(playerProfile.hero_pick_hint || 0) === 1);
}

function FindDeathHintPortrait() {
    const dotaHud = GetDotaHud();
    if (!dotaHud) {
        return null;
    }

    const portraitIds = ["portraitHUD", "PortraitContainer", "HeroPortrait"];
    for (let index = 0; index < portraitIds.length; index++) {
        const portrait = dotaHud.FindChildTraverse(portraitIds[index]);
        if (portrait && portrait.IsValid && portrait.IsValid()) {
            return portrait;
        }
    }

    return null;
}

function DockDeathHintAbovePortrait() {
    if (!EnsureDeathHintPanels() || !DeathHintRoot.GetPositionWithinWindow) {
        return;
    }

    const portrait = FindDeathHintPortrait();
    if (!portrait || !portrait.GetPositionWithinWindow) {
        return;
    }

    const rootPosition = DeathHintRoot.GetPositionWithinWindow();
    const portraitPosition = portrait.GetPositionWithinWindow();
    if (!rootPosition || !portraitPosition) {
        return;
    }

    const portraitWidth = Number(portrait.actuallayoutwidth || 0);
    const dialogWidth = Math.max(276, Number(DeathHintDialog.actuallayoutwidth || 0));
    const dialogHeight = Math.max(130, Number(DeathHintDialog.actuallayoutheight || 0));
    const x = Math.round(Number(portraitPosition.x) - Number(rootPosition.x) + (portraitWidth - dialogWidth) * 0.5);
    const y = Math.round(Number(portraitPosition.y) - Number(rootPosition.y) - dialogHeight - 14);

    if (!Number.isFinite(x) || !Number.isFinite(y)) {
        return;
    }

    DeathHintDialog.style.horizontalAlign = "left";
    DeathHintDialog.style.verticalAlign = "top";
    DeathHintDialog.style.marginLeft = "0px";
    DeathHintDialog.style.marginBottom = "0px";
    DeathHintDialog.style.position = `${x}px ${Math.max(0, y)}px 0px`;
}

function DisplayDeathHint(tipIndex) {
    const textToken = DEATH_HINT_TEXT_TOKENS[tipIndex];
    if (!textToken || !ShouldShowDeathHintForPlayer() || !EnsureDeathHintPanels()) {
        return;
    }

    GameUI.CustomUIConfig().death_hint_event_timers_highlighted = tipIndex === 1;
    DeathHintLastShownIndex = Math.max(DeathHintLastShownIndex, tipIndex);
    const animationToken = ++DeathHintAnimationToken;
    DeathHintText.text = $.Localize(textToken);
    DeathHintDialog.RemoveClass("Visible");
    DeathHintDialog.visible = true;
    DockDeathHintAbovePortrait();

    $.Schedule(0.05, function () {
        if (animationToken !== DeathHintAnimationToken || !EnsureDeathHintPanels()) {
            return;
        }

        DockDeathHintAbovePortrait();
        DeathHintDialog.AddClass("Visible");
    });
}

function ShowDeathHint(event) {
    const tipIndex = Number(event && event.tip_index || 0);
    if (!DEATH_HINT_TEXT_TOKENS[tipIndex]) {
        return;
    }

    DeathHintLastServerEventAt = Game.GetGameTime();
    DisplayDeathHint(tipIndex);
}

function DeathHintThink() {
    const localPlayerID = Players.GetLocalPlayer();
    const heroEntityIndex = Players.GetPlayerHeroEntityIndex(localPlayerID);

    if (heroEntityIndex !== -1) {
        const isAlive = Entities.IsAlive(heroEntityIndex);
        if (DeathHintLastAlive === true && !isAlive && DeathHintLastShownIndex < DEATH_HINT_MAX_INDEX) {
            const detectedAt = Game.GetGameTime();
            $.Schedule(0.5, function () {
                if (DeathHintLastShownIndex >= DEATH_HINT_MAX_INDEX || DeathHintLastServerEventAt >= detectedAt - 0.75) {
                    return;
                }

                DisplayDeathHint(DeathHintLastShownIndex + 1);
            });
        }

        DeathHintLastAlive = isAlive;
    }

    if (DeathHintLastShownIndex < DEATH_HINT_MAX_INDEX) {
        $.Schedule(0.1, DeathHintThink);
    }
}

function CloseDeathHint() {
    if (!EnsureDeathHintPanels()) {
        return;
    }

    const animationToken = ++DeathHintAnimationToken;
    DeathHintDialog.RemoveClass("Visible");
    $.Schedule(0.28, function () {
        if (animationToken === DeathHintAnimationToken && EnsureDeathHintPanels()) {
            DeathHintDialog.visible = false;
            GameUI.CustomUIConfig().death_hint_event_timers_highlighted = false;
        }
    });
}

(function () {
    GameUI.CustomUIConfig().death_hint_event_timers_highlighted = false;
    if (Game.IsInToolsMode && Game.IsInToolsMode()) return;

    GameEvents.Subscribe("new_player_death_hint", ShowDeathHint);
    $.Schedule(0.0, DeathHintThink);
})();
