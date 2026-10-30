"use strict";

var Menu = {};

(function() {
    const mainPanel = $("#MenuMainPanel");
    const OvervodkaHamster = $("#OvervodkaHamster");
    const ModelPreview3 = $("#ModelPreview3");
    const ModelPreview = $("#ModelPreview");
    const ModelPreview2 = $("#ModelPreview2");
    const ModelPreview4 = $("#ModelPreview4");
    const TipPreview = $("#TipPreview");
    const DoubleRatingPreview = $("#DoubleRatingPreview");
    const MenuOpenDailyBadge = $("#MenuOpenDailyBadge");
    const MenuStoreDailyBadge = $("#MenuStoreDailyBadge");
    const StoreCasesDailyBadge = $("#StoreCasesDailyBadge");
    const localSteamID = GetSteamID32(Players.GetLocalPlayer()).toString();
    let dailyBadgeRefreshToken = 0;
    
    const contentPanels = {
        Leaderboard: $("#Content_Leaderboard"),
        ChatWheel: $("#Content_ChatWheel"),
        Store: $("#Content_Store"),
        Prime: $("#Content_Prime"),
        Donate: $("#Content_Donate")
    };
    const tabButtons = {
        Leaderboard: $("#TabButton_Leaderboard"),
        ChatWheel: $("#TabButton_ChatWheel"),
        Store: $("#TabButton_Store"),
        Prime: $("#TabButton_Prime"),
        Donate: $("#TabButton_Donate")
    };

    function EnsurePrimePreviewScene(parentPanel, panelId, desiredUnit, style) {
        if (!parentPanel) {
            return null;
        }

        let previewPanel = parentPanel.FindChildTraverse(panelId);
        if (previewPanel) {
            const currentUnit = previewPanel.GetAttributeString("overvodka_unit", "");
            if (currentUnit === desiredUnit) {
                return previewPanel;
            }

            previewPanel.DeleteAsync(0);
        }

        previewPanel = $.CreatePanel("DOTAScenePanel", parentPanel, panelId, {
            class: "hero_model_strategy",
            style: style,
            unit: desiredUnit,
            particleonly: "false",
            renderdeferred: "false",
            antialias: "true",
            renderwaterreflections: "true",
            allowrotation: "true",
            drawbackground: "false"
        });
        previewPanel.SetAttributeString("overvodka_unit", desiredUnit);
        return previewPanel;
    }

    function RefreshPrimePreviewUnits() {
        try {
            EnsurePrimePreviewScene(ModelPreview3, "PrimePreviewDrunScene", "dark_drun_loadout", "width:68%;height:92%;");
            EnsurePrimePreviewScene(
                ModelPreview,
                "PrimePreviewSansScene",
                "sans_arcana_loadout",
                "width:48%;height:80%;"
            );
            EnsurePrimePreviewScene(
                ModelPreview2,
                "PrimePreviewInvincibleScene",
                "invincible_arcana_loadout",
                "width:48%;height:80%;"
            );
            EnsurePrimePreviewScene(ModelPreview4, "PrimePreviewMacanScene", "macan_arcana_loadout", "width:70%;height:95%;");
        } catch (e) {
            $.Msg("[Menu] RefreshPrimePreviewUnits error:", e);
        }
    }

    if (ModelPreview3) {
        ModelPreview3.SetHasClass("Visible", false);
    }
    if (ModelPreview) {
        ModelPreview.SetHasClass("Visible", false);
    }
    if (ModelPreview2) {
        ModelPreview2.SetHasClass("Visible", false);
    }
    if (ModelPreview4) {
        ModelPreview4.SetHasClass("Visible", false);
    }

    const primePreviewPanels = [
        ModelPreview3,
        ModelPreview,
        ModelPreview2,
        ModelPreview4,
        TipPreview,
        DoubleRatingPreview
    ];

    function SetDailyRouletteBadgeVisible(isVisible) {
        const visible = !!isVisible;
        const badges = [
            MenuOpenDailyBadge,
            MenuStoreDailyBadge,
            StoreCasesDailyBadge
        ];

        for (let i = 0; i < badges.length; i++) {
            if (badges[i]) {
                badges[i].SetHasClass("Visible", visible);
            }
        }
    }

    function ScheduleDailyRouletteBadge(remainingSeconds) {
        dailyBadgeRefreshToken++;
        const token = dailyBadgeRefreshToken;
        let remaining = Math.max(0, Number(remainingSeconds || 0));

        function tick() {
            if (token !== dailyBadgeRefreshToken) return;
            if (remaining <= 0) {
                SetDailyRouletteBadgeVisible(true);
                return;
            }

            const delay = Math.min(remaining, 3600);
            remaining -= delay;
            $.Schedule(delay, tick);
        }

        tick();
    }

    function UpdateDailyRouletteBadge(status) {
        dailyBadgeRefreshToken++;
        if (status && status.available) {
            SetDailyRouletteBadgeVisible(true);
            return;
        }

        SetDailyRouletteBadgeVisible(false);
        if (status && Number(status.remaining_seconds || 0) > 0) {
            ScheduleDailyRouletteBadge(status.remaining_seconds);
        }
    }

    CustomNetTables.SubscribeNetTableListener("daily_roulette", function (tableName, key, data) {
        if (key === localSteamID) {
            UpdateDailyRouletteBadge(data);
        }
    });

    const initialDailyRouletteStatus = CustomNetTables.GetTableValue("daily_roulette", localSteamID);
    if (initialDailyRouletteStatus) {
        UpdateDailyRouletteBadge(initialDailyRouletteStatus);
    }
    GameEvents.SendCustomGameEventToServer("daily_roulette_request_status", {});

    function SetPrimePreviewVisible(isVisible) {
        for (let i = 0; i < primePreviewPanels.length; i++) {
            if (primePreviewPanels[i]) {
                primePreviewPanels[i].SetHasClass("Visible", isVisible);
            }
        }
    }
    
    let isMenuOpen = false;
    let currentTab = null;

    Menu.Toggle = function() {
        isMenuOpen = !isMenuOpen;
        mainPanel.SetHasClass("Visible", isMenuOpen);
        OvervodkaHamster.SetHasClass("Visible", isMenuOpen);
        RefreshPrimePreviewUnits();

        if (!isMenuOpen) {
            SetPrimePreviewVisible(false);
            if (Store && Store.HideCoinsTooltip) {
                Store.HideCoinsTooltip();
            }
            if (typeof CasesChestAnimation !== "undefined" && CasesChestAnimation && CasesChestAnimation.Close) {
                CasesChestAnimation.Close();
            }
        }
        Game.EmitSound("UUI_SOUNDS.OvervodkaMenu");

        if (isMenuOpen && currentTab === null) {
            Menu.SwitchTab('Leaderboard');
        }
        else {
            SetPrimePreviewVisible(currentTab === 'Prime' && isMenuOpen);
        }
    };

    Menu.SwitchTab = function(tabName) {
        if (currentTab === tabName) return;
        
        Game.EmitSound("ui_topmenu_select");
        currentTab = tabName;
        RefreshPrimePreviewUnits();
        
        const isPrimeOpen = tabName === 'Prime';
        SetPrimePreviewVisible(isPrimeOpen);
        if (Store && Store.HideCoinsTooltip && tabName !== 'Store') {
            Store.HideCoinsTooltip();
        }
        if (tabName !== 'Store' && typeof CasesChestAnimation !== "undefined" && CasesChestAnimation && CasesChestAnimation.Close) {
            CasesChestAnimation.Close();
        }

        for (const name in tabButtons) {
            tabButtons[name].SetHasClass("Selected", name === tabName);
            contentPanels[name].SetHasClass("Visible", name === tabName);
        }

        if (tabName === 'Leaderboard' && Leaderboard && Leaderboard.Initialize) {
            Leaderboard.Initialize();
        } else if (tabName === 'ChatWheel' && ChatWheel && ChatWheel.Initialize) {
            ChatWheel.Initialize();
        } else if (tabName === 'Store' && Store && Store.Initialize) {
            Store.Initialize();
        } else if (tabName === 'Prime' && Prime && Prime.Initialize) {
            Prime.Initialize();
        } else if (tabName === 'Donate' && Donate && Donate.Initialize) {
            Donate.Initialize();
        }
    };

    Menu.OpenDailyRoulette = function() {
        if (!isMenuOpen) {
            Menu.Toggle();
        }
        Menu.SwitchTab('Store');
        if (Store && Store.SwitchCategory) {
            Store.SwitchCategory('cases');
        }
    };

    GameEvents.Subscribe("update_preview_open_daily_roulette", function() {
        Menu.OpenDailyRoulette();
    });
})();
