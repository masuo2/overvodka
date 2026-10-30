"use strict";

var UpdatePreview = {};

(function () {
    const root = $.GetContextPanel();
    const panel = $("#UpdatePreviewPanel");
    const bulletList = $("#UpdatePreviewBulletList");
    const bulletLabels = root.FindChildrenWithClassTraverse("UpdatePreviewBulletText");
    let requested = false;
    let actionSent = false;

    function ResizePanel() {
        const screenWidth = Number(Game.GetScreenWidth ? Game.GetScreenWidth() : 1920) || 1920;
        const screenHeight = Number(Game.GetScreenHeight ? Game.GetScreenHeight() : 1080) || 1080;
        const width = Math.floor(Math.min(800, screenWidth * 0.78, screenHeight * 0.82 * 4 / 3));

        panel.style.width = width + "px";
        panel.style.height = Math.floor(width * 3 / 4) + "px";
    }

    function FitBulletText() {
        let longestLine = 0;
        for (let i = 0; i < bulletLabels.length; i++) {
            longestLine = Math.max(longestLine, String(bulletLabels[i].text || "").length);
        }

        bulletList.SetHasClass("Compact", longestLine > 36);
        bulletList.SetHasClass("VeryCompact", longestLine > 48);
    }

    function RequestStatus() {
        if (requested || !Game.GameStateIs(DOTA_GameState.DOTA_GAMERULES_STATE_HERO_SELECTION)) {
            return;
        }

        requested = true;
        GameEvents.SendCustomGameEventToServer("update_preview_request_status", {});
    }

    function SubmitAction(action) {
        if (actionSent) return;
        actionSent = true;
        root.RemoveClass("Visible");
        GameEvents.SendCustomGameEventToServer("update_preview_action", { action: action });
    }

    UpdatePreview.Close = function () {
        SubmitAction("close");
    };

    UpdatePreview.Claim = function () {
        SubmitAction("claim");
    };

    GameEvents.Subscribe("update_preview_show", function () {
        actionSent = false;
        ResizePanel();
        FitBulletText();
        root.AddClass("Visible");
    });

    GameEvents.Subscribe("game_rules_state_change", RequestStatus);
    $.Schedule(0.0, RequestStatus);
})();
