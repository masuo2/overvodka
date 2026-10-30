"use strict";

(function () {
    let lastCtrlDown = false;

    function TrackCtrl() {
        const ctrlDown = GameUI.IsControlDown();

        if (ctrlDown !== lastCtrlDown) {
            lastCtrlDown = ctrlDown;

            GameEvents.SendCustomGameEventToServer("overvodka_ctrl_state_changed", {
                ctrl_down: ctrlDown ? 1 : 0,
            });
        }

        $.Schedule(0.03, TrackCtrl);
    }

    TrackCtrl();
})();
