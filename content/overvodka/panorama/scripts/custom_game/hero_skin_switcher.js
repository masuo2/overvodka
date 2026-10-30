const HeroSkinSwitcherRoot = $.GetContextPanel();
let HeroSkinSwitcherOriginalParent = null;
let HeroSkinSwitcherPanel = null;
let HeroSkinBaseButton = null;
let HeroSkinSpecialButton = null;
let HeroSkinBaseButtonLabel = null;
let HeroSkinSpecialButtonLabel = null;
let HeroSkinWarningPanel = null;
let HeroSkinWarningLabel = null;
let HeroSkinSubscribeButton = null;
let HeroSkinSubscribeButtonLabel = null;
let HeroSkinSubscribeButtonPrice = null;
let HeroSkinSwitcherUpdateToken = 0;
let HeroSkinSwitcherPulseToken = 0;
let HeroSkinSwitcherWarningToken = 0;
let HeroSkinPendingPurchaseItemId = null;
let HeroSkinPendingEquipItemId = null;
let HeroSkinPendingEquipRequestItemId = null;
let OvervodkaFacetSwitcherPanel = null;
let OvervodkaFacetSwitcherButtons = null;
let OvervodkaFacetButtonPanels = {};
let OvervodkaFacetSignature = "";
let OvervodkaFacetHeroName = "";
let OvervodkaFacetPendingName = "";
let OvervodkaFacetPendingToken = 0;

const OVERVODKA_FACET_COLOR_CLASSES = {
    red: "FacetColorRed",
    green: "FacetColorGreen",
    blue: "FacetColorBlue",
    purple: "FacetColorPurple",
    yellow: "FacetColorYellow",
};

function IsHeroSkinSwitcherGameState() {
    return Game.GameStateIs(DOTA_GameState.DOTA_GAMERULES_STATE_HERO_SELECTION) ||
        Game.GameStateIs(DOTA_GameState.DOTA_GAMERULES_STATE_STRATEGY_TIME);
}

function GetOvervodkaFacetCatalog(heroName) {
    return heroName ? CustomNetTables.GetTableValue("overvodka_facets", heroName) : null;
}

function GetOvervodkaFacetPlayerState(playerId) {
    return CustomNetTables.GetTableValue("overvodka_facets", "player_" + playerId);
}

function GetOvervodkaFacetEntry(catalog, index) {
    return catalog ? (catalog[String(index)] || catalog[index]) : null;
}

function GetOvervodkaFacetSignature(catalog) {
    const parts = [];
    const count = Number(catalog && catalog.count) || 0;
    for (let index = 1; index <= count; index++) {
        const facet = GetOvervodkaFacetEntry(catalog, index);
        if (facet) {
            parts.push([facet.name, facet.icon, facet.color, facet.gradient_id].join(":"));
        }
    }
    return parts.join("|");
}

function GetOvervodkaFacetColorClass(color) {
    return OVERVODKA_FACET_COLOR_CLASSES[String(color || "").toLowerCase()] || "FacetColorGray";
}

function GetOvervodkaFacetGradientClass(gradientId) {
    const id = Math.max(0, Math.min(3, Number(gradientId) || 0));
    return "FacetGradient" + id;
}

function SetOvervodkaFacetButtonState(selectedFacet, locked) {
    for (const facetName in OvervodkaFacetButtonPanels) {
        const button = OvervodkaFacetButtonPanels[facetName];
        if (!button || (button.IsValid && !button.IsValid())) {
            continue;
        }
        button.SetHasClass("IsSelected", facetName === selectedFacet);
        button.SetHasClass("IsLocked", locked);
        button.enabled = !locked;
    }
}

function SelectOvervodkaFacet(heroName, facetName, button) {
    const playerId = GetOvervodkaLocalPlayerID();
    const state = GetOvervodkaFacetPlayerState(playerId);
    const locked = !IsHeroSkinSwitcherGameState() || !state || state.locked === 1 || state.locked === true;
    if (locked || state.hero_name !== heroName || (OvervodkaFacetPendingName || state.facet_name) === facetName) {
        return;
    }

    OvervodkaFacetPendingName = facetName;
    const sharedState = GetOvervodkaUiSharedState();
    const token = Math.max(OvervodkaFacetPendingToken, Number(state.request_id) || 0, sharedState.facetRequestID || 0) + 1;
    sharedState.facetRequestID = OvervodkaFacetPendingToken = token;
    SetOvervodkaFacetButtonState(facetName, false);
    PlayHeroSkinSwitcherButtonFeedback(button);
    GameEvents.SendCustomGameEventToServer("overvodka_facet_select", { facet_name: facetName, request_id: token });

    $.Schedule(3, function () {
        if (token !== OvervodkaFacetPendingToken) {
            return;
        }
        OvervodkaFacetPendingName = "";
        RefreshHeroSkinSwitcherState();
    });
}

function RebuildOvervodkaFacetButtons(heroName, catalog) {
    OvervodkaFacetSwitcherButtons.RemoveAndDeleteChildren();
    OvervodkaFacetButtonPanels = {};

    const count = Number(catalog && catalog.count) || 0;
    for (let index = 1; index <= count; index++) {
        const facet = GetOvervodkaFacetEntry(catalog, index);
        if (!facet || !facet.name) {
            continue;
        }

        const button = $.CreatePanel("Button", OvervodkaFacetSwitcherButtons, "");
        button.AddClass("OvervodkaFacetButton");
        button.AddClass(GetOvervodkaFacetColorClass(facet.color));
        button.AddClass(GetOvervodkaFacetGradientClass(facet.gradient_id));

        const gradient = $.CreatePanel("Panel", button, "");
        gradient.AddClass("OvervodkaFacetGradient");
        gradient.hittest = false;

        const content = $.CreatePanel("Panel", button, "");
        content.AddClass("OvervodkaFacetButtonContent");
        content.hittest = false;

        if (facet.icon) {
            const icon = $.CreatePanel("Image", content, "");
            icon.AddClass("OvervodkaFacetIcon");
            icon.SetImage("s2r://panorama/images/hud/facets/icons/" + facet.icon + "_png.vtex");
            icon.hittest = false;
        }

        const label = $.CreatePanel("Label", content, "");
        label.AddClass("OvervodkaFacetLabel");
        label.text = $.Localize("#DOTA_Tooltip_Facet_" + facet.name);
        label.hittest = false;

        button.SetPanelEvent("onactivate", function () {
            SelectOvervodkaFacet(heroName, facet.name, button);
        });
        button.SetPanelEvent("onmouseover", function () {
            $.DispatchEvent("DOTAShowTextTooltip", button, $.Localize("#DOTA_Tooltip_Facet_" + facet.name + "_Description"));
        });
        button.SetPanelEvent("onmouseout", function () {
            $.DispatchEvent("DOTAHideTextTooltip");
        });
        OvervodkaFacetButtonPanels[facet.name] = button;
    }
}

function RefreshOvervodkaFacetSwitcher(heroName, playerId) {
    const catalog = GetOvervodkaFacetCatalog(heroName);
    const state = GetOvervodkaFacetPlayerState(playerId);
    const facetCount = Number(catalog && catalog.count) || 0;
    const shouldShow = IsHeroSkinSwitcherGameState() && facetCount > 0;
    HeroSkinSwitcherRoot.SetHasClass("HasManyFacets", shouldShow && facetCount > 2);
    OvervodkaFacetSwitcherPanel.visible = shouldShow;
    if (!shouldShow) {
        OvervodkaFacetPendingName = "";
        OvervodkaFacetPendingToken++;
        return false;
    }

    const signature = GetOvervodkaFacetSignature(catalog);
    if (OvervodkaFacetHeroName !== heroName || OvervodkaFacetSignature !== signature) {
        OvervodkaFacetHeroName = heroName;
        OvervodkaFacetSignature = signature;
        OvervodkaFacetPendingName = "";
        OvervodkaFacetPendingToken++;
        RebuildOvervodkaFacetButtons(heroName, catalog);
    }

    if (state && state.hero_name === heroName && Number(state.request_id) === OvervodkaFacetPendingToken) {
        OvervodkaFacetPendingName = "";
        OvervodkaFacetPendingToken++;
    }
    const locked = !state || state.hero_name !== heroName || state.locked === 1 || state.locked === true;
    const selectedFacet = OvervodkaFacetPendingName || (state && state.hero_name === heroName ? state.facet_name : "");
    SetOvervodkaFacetButtonState(selectedFacet, locked);
    return true;
}

function EnsureHeroSkinSwitcherOriginalParent() {
    if (
        HeroSkinSwitcherOriginalParent &&
        HeroSkinSwitcherOriginalParent.IsValid &&
        HeroSkinSwitcherOriginalParent.IsValid()
    ) {
        return HeroSkinSwitcherOriginalParent;
    }

    if (HeroSkinSwitcherRoot && HeroSkinSwitcherRoot.GetParent) {
        const parent = HeroSkinSwitcherRoot.GetParent();
        if (parent && parent.IsValid && parent.IsValid()) {
            HeroSkinSwitcherOriginalParent = parent;
        }
    }

    return HeroSkinSwitcherOriginalParent;
}

function UpdateHeroSkinSwitcherDock() {
    if (!(HeroSkinSwitcherRoot && HeroSkinSwitcherRoot.GetParent && HeroSkinSwitcherRoot.SetParent)) {
        return;
    }

    const originalParent = EnsureHeroSkinSwitcherOriginalParent();
    if (!(originalParent && originalParent.IsValid && originalParent.IsValid())) {
        return;
    }

    let targetParent = originalParent;
    if (Game.GameStateIs(DOTA_GameState.DOTA_GAMERULES_STATE_STRATEGY_TIME)) {
        const strategyScreen = FindDotaHudElement("StrategyScreen");
        if (strategyScreen && strategyScreen.IsValid && strategyScreen.IsValid()) {
            targetParent = strategyScreen;
        }
    }

    if (HeroSkinSwitcherRoot.GetParent() !== targetParent) {
        HeroSkinSwitcherRoot.SetParent(targetParent);
    }
}

function EnsureHeroSkinSwitcherPanels() {
    if (
        HeroSkinSwitcherPanel &&
        HeroSkinSwitcherPanel.IsValid &&
        HeroSkinSwitcherPanel.IsValid() &&
        HeroSkinBaseButton &&
        HeroSkinBaseButton.IsValid &&
        HeroSkinBaseButton.IsValid() &&
        HeroSkinSpecialButton &&
        HeroSkinSpecialButton.IsValid &&
        HeroSkinSpecialButton.IsValid() &&
        HeroSkinBaseButtonLabel &&
        HeroSkinBaseButtonLabel.IsValid &&
        HeroSkinBaseButtonLabel.IsValid() &&
        HeroSkinSpecialButtonLabel &&
        HeroSkinSpecialButtonLabel.IsValid &&
        HeroSkinSpecialButtonLabel.IsValid() &&
        HeroSkinWarningPanel &&
        HeroSkinWarningPanel.IsValid &&
        HeroSkinWarningPanel.IsValid() &&
        HeroSkinWarningLabel &&
        HeroSkinWarningLabel.IsValid &&
        HeroSkinWarningLabel.IsValid() &&
        HeroSkinSubscribeButton &&
        HeroSkinSubscribeButton.IsValid &&
        HeroSkinSubscribeButton.IsValid() &&
        HeroSkinSubscribeButtonLabel &&
        HeroSkinSubscribeButtonLabel.IsValid &&
        HeroSkinSubscribeButtonLabel.IsValid() &&
        HeroSkinSubscribeButtonPrice &&
        HeroSkinSubscribeButtonPrice.IsValid &&
        HeroSkinSubscribeButtonPrice.IsValid() &&
        OvervodkaFacetSwitcherPanel &&
        OvervodkaFacetSwitcherPanel.IsValid &&
        OvervodkaFacetSwitcherPanel.IsValid() &&
        OvervodkaFacetSwitcherButtons &&
        OvervodkaFacetSwitcherButtons.IsValid &&
        OvervodkaFacetSwitcherButtons.IsValid()
    ) {
        return true;
    }

    HeroSkinSwitcherPanel = HeroSkinSwitcherRoot.FindChildTraverse("HeroSkinSwitcher");
    HeroSkinBaseButton = HeroSkinSwitcherRoot.FindChildTraverse("HeroSkinBaseButton");
    HeroSkinSpecialButton = HeroSkinSwitcherRoot.FindChildTraverse("HeroSkinSpecialButton");
    HeroSkinBaseButtonLabel = HeroSkinSwitcherRoot.FindChildTraverse("HeroSkinBaseButtonLabel");
    HeroSkinSpecialButtonLabel = HeroSkinSwitcherRoot.FindChildTraverse("HeroSkinSpecialButtonLabel");
    HeroSkinWarningPanel = HeroSkinSwitcherRoot.FindChildTraverse("HeroSkinSwitcherWarning");
    HeroSkinWarningLabel = HeroSkinSwitcherRoot.FindChildTraverse("HeroSkinSwitcherWarningLabel");
    HeroSkinSubscribeButton = HeroSkinSwitcherRoot.FindChildTraverse("HeroSkinSubscribeButton");
    HeroSkinSubscribeButtonLabel = HeroSkinSwitcherRoot.FindChildTraverse("HeroSkinSubscribeButtonLabel");
    HeroSkinSubscribeButtonPrice = HeroSkinSwitcherRoot.FindChildTraverse("HeroSkinSubscribeButtonPrice");
    OvervodkaFacetSwitcherPanel = HeroSkinSwitcherRoot.FindChildTraverse("OvervodkaFacetSwitcher");
    OvervodkaFacetSwitcherButtons = HeroSkinSwitcherRoot.FindChildTraverse("OvervodkaFacetSwitcherButtons");

    return !!(
        HeroSkinSwitcherPanel &&
        HeroSkinBaseButton &&
        HeroSkinSpecialButton &&
        HeroSkinBaseButtonLabel &&
        HeroSkinSpecialButtonLabel &&
        HeroSkinWarningPanel &&
        HeroSkinWarningLabel &&
        HeroSkinSubscribeButton &&
        HeroSkinSubscribeButtonLabel &&
        HeroSkinSubscribeButtonPrice &&
        OvervodkaFacetSwitcherPanel &&
        OvervodkaFacetSwitcherButtons
    );
}

function GetHeroSkinSwitcherLocalHeroName() {
    const localPlayerId = GetOvervodkaLocalPlayerID();
    const playerInfo = Game.GetPlayerInfo(localPlayerId) || Game.GetLocalPlayerInfo();
    if (!playerInfo) {
        return "";
    }

    return String(playerInfo.player_selected_hero || "");
}

function GetHeroSkinSwitcherModelLoadoutPanel() {
    return FindDotaHudElement("HeroModelLoadout");
}

function IsHeroSkinSwitcherPanelAlive(panel) {
    return !!(panel && (!panel.IsValid || panel.IsValid()));
}

function ClearHeroSkinSwitcherPreviewModel() {
    const strategyScreen = FindDotaHudElement("StrategyScreen");
    const existingPanel = strategyScreen ? strategyScreen.FindChildTraverse("custom_hero_model_panel") : null;
    if (IsHeroSkinSwitcherPanelAlive(existingPanel)) {
        existingPanel.DeleteAsync(0);
    }

    const heroModelLoadout = GetHeroSkinSwitcherModelLoadoutPanel();
    if (heroModelLoadout) {
        heroModelLoadout.style.visibility = "visible";
    }
}

function RefreshHeroSkinSwitcherPreviewModel(heroName) {
    const localPlayerId = GetOvervodkaLocalPlayerID();
    const config = GetHeroSkinConfig(heroName);
    const strategyScreen = FindDotaHudElement("StrategyScreen");
    const heroModelLoadout = GetHeroSkinSwitcherModelLoadoutPanel();
    if (!strategyScreen || !heroModelLoadout || !config) {
        ClearHeroSkinSwitcherPreviewModel();
        return;
    }

    if (!IsSpecialHeroSkinEquippedForPlayer(localPlayerId, heroName)) {
        ClearHeroSkinSwitcherPreviewModel();
        return;
    }

    heroModelLoadout.style.visibility = "collapse";

    const desiredUnit = config.previewUnit;
    const existingPanel = strategyScreen.FindChildTraverse("custom_hero_model_panel");
    if (IsHeroSkinSwitcherPanelAlive(existingPanel)) {
        const currentUnit = existingPanel.GetAttributeString("overvodka_unit", "");
        if (currentUnit === desiredUnit) {
            existingPanel.style.visibility = "visible";
            return;
        }

        existingPanel.DeleteAsync(0);
    }

    const customModelPanel = $.CreatePanel("DOTAScenePanel", strategyScreen, "custom_hero_model_panel", {
        class: "hero_model_strategy",
        style: "width:45%;height:100%;margin-top:0px;",
        drawbackground: true,
        unit: desiredUnit,
        particleonly: "false",
        renderdeferred: "false",
        antialias: "false",
        renderwaterreflections: "false",
        allowrotation: "true"
    });
    customModelPanel.SetAttributeString("overvodka_unit", desiredUnit);

    try {
        const firstChild = strategyScreen.GetChild(0);
        if (firstChild && strategyScreen.MoveChildBefore) {
            strategyScreen.MoveChildBefore(customModelPanel, firstChild);
        }
    } catch (error) {
    }
}

function ApplyHeroSkinSwitcherSelection(heroName, equipSpecialSkin) {
    const config = GetHeroSkinConfig(heroName);
    const localPlayerId = GetOvervodkaLocalPlayerID();
    if (!config) {
        return;
    }

    SetLocalHeroSkinSelectionOverride(heroName, equipSpecialSkin ? config.itemId : null);
    RequestHeroSkinSwitcherPreviewSound(heroName, equipSpecialSkin);

    const actuallyEquippedSpecialSkin = GetEquippedSkinForPlayer(localPlayerId) === config.itemId;
    const hasSpecialSkinAccess = HasAccessToSpecialHeroSkin(localPlayerId, heroName);

    if (equipSpecialSkin) {
        if (hasSpecialSkinAccess && !actuallyEquippedSpecialSkin) {
            GameEvents.SendCustomGameEventToServer("store_equip_item", {
                item_id: config.itemId,
                item_type: "skins"
            });
        }
    } else {
        if (actuallyEquippedSpecialSkin) {
            GameEvents.SendCustomGameEventToServer("store_unequip_item", {
                item_type: "skins"
            });
        }
    }

    RefreshHeroSkinSwitcherState();
    RefreshHeroSkinSwitcherPreviewModel(heroName);
}

function RequestHeroSkinSwitcherPreviewSound(heroName, equipSpecialSkin) {
    const config = GetHeroSkinConfig(heroName);
    if (!config || !config.pickSoundBase) {
        return;
    }

    GameEvents.SendCustomGameEventToServer("hero_skin_switcher_preview_sound", {
        hero_name: heroName,
        preview_special_skin: equipSpecialSkin ? 1 : 0
    });
}

function HideHeroSkinPrimeWarning() {
    if (!HeroSkinWarningPanel) {
        return;
    }

    HeroSkinSwitcherWarningToken++;
    HeroSkinWarningPanel.SetHasClass("Visible", false);
}

function ShowHeroSkinPrimeWarning(textToken) {
    if (!HeroSkinWarningPanel || !HeroSkinWarningLabel) {
        return;
    }

    HeroSkinWarningLabel.text = $.Localize(textToken || "#HeroSkinToggle_PrimeOnly");
    const warningToken = ++HeroSkinSwitcherWarningToken;
    HeroSkinWarningPanel.SetHasClass("Visible", true);

    $.Schedule(5, function () {
        if (warningToken !== HeroSkinSwitcherWarningToken) {
            return;
        }

        HideHeroSkinPrimeWarning();
    });
}

function PlayHeroSkinSwitcherButtonFeedback(buttonPanel) {
    Game.EmitSound("UUI_SOUNDS.SkinChange");

    if (!buttonPanel) {
        return;
    }

    const pulseToken = ++HeroSkinSwitcherPulseToken;
    buttonPanel.SetHasClass("ButtonPulse", false);
    $.Schedule(0.0, function () {
        if (pulseToken !== HeroSkinSwitcherPulseToken || !buttonPanel || (buttonPanel.IsValid && !buttonPanel.IsValid())) {
            return;
        }

        buttonPanel.SetHasClass("ButtonPulse", true);
        $.Schedule(0.09, function () {
            if (!buttonPanel || (buttonPanel.IsValid && !buttonPanel.IsValid())) {
                return;
            }

            buttonPanel.SetHasClass("ButtonPulse", false);
        });
    });
}

function OpenHeroSkinPrimeSubscribe() {
    $.DispatchEvent("ExternalBrowserGoToURL", "https://overvodka.com/donate?category=prime");
}

function GetHeroSkinActionState(heroName, playerId) {
    const config = GetHeroSkinConfig(heroName);
    if (!config || !IsSpecialHeroSkinEquippedForPlayer(playerId, heroName) || HasAccessToSpecialHeroSkin(playerId, heroName)) {
        return null;
    }

    if (config.accessType === "prime") {
        return {
            kind: "prime",
            warningTextToken: "#HeroSkinToggle_PrimeOnly",
            buttonTextToken: "#Store_Need_Prime_Button",
            priceText: "",
        };
    }

    const itemData = GetStoreItemData(config.itemId);
    const priceValue = itemData && typeof itemData.price !== "undefined" ? itemData.price : config.price;
    return {
        kind: "purchase",
        warningTextToken: "#HeroSkinToggle_NotOwned",
        buttonTextToken: "#Store_Buy_Item",
        priceText: typeof priceValue !== "undefined" && priceValue !== null ? String(priceValue) : "",
    };
}

function OnHeroSkinActionButtonClick(heroName, playerId) {
    const config = GetHeroSkinConfig(heroName);
    const actionState = GetHeroSkinActionState(heroName, playerId);
    if (!config || !actionState) {
        return;
    }

    Game.EmitSound("ui.option_toggle");

    if (actionState.kind === "prime") {
        OpenHeroSkinPrimeSubscribe();
        return;
    }

    HeroSkinPendingPurchaseItemId = config.itemId;
    HideHeroSkinPrimeWarning();
    GameEvents.SendCustomGameEventToServer("store_buy_item", {
        item_id: config.itemId,
    });
}

function RefreshHeroSkinSwitcherState() {
    UpdateHeroSkinSwitcherDock();
    if (typeof RefreshSelectedHeroSkinName === "function") {
        RefreshSelectedHeroSkinName();
    }
    if (!EnsureHeroSkinSwitcherPanels()) {
        return;
    }

    const heroName = GetHeroSkinSwitcherLocalHeroName();
    const localPlayerId = GetOvervodkaLocalPlayerID();
    const config = GetHeroSkinConfig(heroName);
    const shouldShowSkin = IsHeroSkinSwitcherGameState() && !!config;
    const shouldShowFacets = RefreshOvervodkaFacetSwitcher(heroName, localPlayerId);
    const shouldShowRoot = shouldShowSkin || shouldShowFacets;

    HeroSkinSwitcherPanel.visible = shouldShowSkin;
    HeroSkinSwitcherRoot.SetHasClass("Visible", shouldShowRoot);
    HeroSkinSwitcherRoot.SetHasClass("HasFacetsOnly", shouldShowFacets && !shouldShowSkin);
    HeroSkinSwitcherRoot.visible = shouldShowRoot;

    if (!shouldShowSkin) {
        ClearHeroSkinSwitcherPreviewModel();
        HideHeroSkinPrimeWarning();
        HeroSkinSubscribeButton.SetHasClass("Visible", false);
        HeroSkinSubscribeButton.SetHasClass("HasPrice", false);
        HeroSkinSubscribeButton.SetHasClass("IsPrimeAction", false);
        HeroSkinSubscribeButton.SetHasClass("IsPurchaseAction", false);
        HeroSkinSubscribeButton.hittest = false;
        return;
    }

    const hasSpecialSkin = IsSpecialHeroSkinEquippedForPlayer(localPlayerId, heroName);
    const hasSpecialSkinAccess = HasAccessToSpecialHeroSkin(localPlayerId, heroName);
    const actionState = GetHeroSkinActionState(heroName, localPlayerId);
    const shouldShowSubscribeButton = !!actionState;

    HeroSkinBaseButtonLabel.text = $.Localize(config.baseLabel);
    HeroSkinSpecialButtonLabel.text = $.Localize(config.specialLabel);
    if (actionState) {
        HeroSkinWarningLabel.text = $.Localize(actionState.warningTextToken);
    } else {
        HideHeroSkinPrimeWarning();
    }

    HeroSkinBaseButton.SetHasClass("IsSelected", !hasSpecialSkin);
    HeroSkinSpecialButton.SetHasClass("IsSelected", hasSpecialSkin);
    HeroSkinSpecialButton.enabled = true;
    HeroSkinSpecialButton.SetHasClass("IsDisabled", !hasSpecialSkinAccess);
    HeroSkinSubscribeButton.SetHasClass("Visible", shouldShowSubscribeButton);
    HeroSkinSubscribeButton.SetHasClass("HasPrice", !!(actionState && actionState.priceText));
    HeroSkinSubscribeButton.SetHasClass("IsPrimeAction", !!(actionState && actionState.kind === "prime"));
    HeroSkinSubscribeButton.SetHasClass("IsPurchaseAction", !!(actionState && actionState.kind === "purchase"));
    HeroSkinSubscribeButton.hittest = shouldShowSubscribeButton;
    HeroSkinSubscribeButtonLabel.text = $.Localize(actionState ? actionState.buttonTextToken : "#Store_Need_Prime_Button");
    HeroSkinSubscribeButtonPrice.text = actionState ? actionState.priceText : "";
    HeroSkinSubscribeButton.SetPanelEvent("onactivate", function () {
        OnHeroSkinActionButtonClick(heroName, localPlayerId);
    });

    HeroSkinBaseButton.SetPanelEvent("onactivate", function () {
        if (!IsSpecialHeroSkinEquippedForPlayer(localPlayerId, heroName)) {
            return;
        }

        HideHeroSkinPrimeWarning();
        PlayHeroSkinSwitcherButtonFeedback(HeroSkinBaseButton);
        ApplyHeroSkinSwitcherSelection(heroName, false);
    });

    HeroSkinSpecialButton.SetPanelEvent("onactivate", function () {
        if (IsSpecialHeroSkinEquippedForPlayer(localPlayerId, heroName)) {
            return;
        }

        PlayHeroSkinSwitcherButtonFeedback(HeroSkinSpecialButton);
        if (!HasAccessToSpecialHeroSkin(localPlayerId, heroName)) {
            ShowHeroSkinPrimeWarning(actionState ? actionState.warningTextToken : "#HeroSkinToggle_PrimeOnly");
        } else {
            HideHeroSkinPrimeWarning();
        }
        ApplyHeroSkinSwitcherSelection(heroName, true);
    });

    RefreshHeroSkinSwitcherPreviewModel(heroName);
}

function RunHeroSkinSwitcherUpdateLoop() {
    const token = ++HeroSkinSwitcherUpdateToken;

    function Tick() {
        if (token !== HeroSkinSwitcherUpdateToken) {
            return;
        }

        RefreshHeroSkinSwitcherState();
        if (Game.GameStateIsBefore(DOTA_GameState.DOTA_GAMERULES_STATE_PRE_GAME)) {
            $.Schedule(0.25, Tick);
        }
    }

    Tick();
}

(function () {
    GameEvents.Subscribe("dota_player_hero_selection_dirty", RefreshHeroSkinSwitcherState);
    GameEvents.Subscribe("dota_player_update_hero_selection", RefreshHeroSkinSwitcherState);
    CustomNetTables.SubscribeNetTableListener("overvodka_facets", function () {
        RefreshHeroSkinSwitcherState();
    });
    GameEvents.Subscribe("store_buy_response", function (data) {
        const itemId = data && data.item_id ? data.item_id : HeroSkinPendingPurchaseItemId;
        if (!itemId || itemId !== HeroSkinPendingPurchaseItemId) {
            return;
        }

        HeroSkinPendingPurchaseItemId = null;

        if (data.success) {
            Game.EmitSound("General.Buy");
            HideHeroSkinPrimeWarning();
            HeroSkinPendingEquipItemId = itemId;
            HeroSkinPendingEquipRequestItemId = null;
        } else {
            Game.EmitSound("UUI_SOUNDS.NoMoney");
        }

        RefreshHeroSkinSwitcherState();
    });
    CustomNetTables.SubscribeNetTableListener("player_data", function (tableName, key, data) {
        const localSteamId = GetSteamID32(GetOvervodkaLocalPlayerID()).toString();
        if (key !== localSteamId) {
            return;
        }

        const heroName = GetHeroSkinSwitcherLocalHeroName();
        const config = GetHeroSkinConfig(heroName);
        const pendingEquipItemId = HeroSkinPendingEquipItemId;
        const inventory = data && data.inventory ? data.inventory : null;
        const equippedSkin = data && data.equipped_skin ? data.equipped_skin : null;
        const shouldKeepPurchasedPreview =
            pendingEquipItemId &&
            config &&
            config.itemId === pendingEquipItemId &&
            inventory &&
            inventory[pendingEquipItemId];

        if (shouldKeepPurchasedPreview) {
            SetLocalHeroSkinSelectionOverride(heroName, pendingEquipItemId);

            if (equippedSkin === pendingEquipItemId) {
                HeroSkinPendingEquipItemId = null;
                HeroSkinPendingEquipRequestItemId = null;
                ClearLocalHeroSkinSelectionOverrides();
            } else if (HeroSkinPendingEquipRequestItemId !== pendingEquipItemId) {
                HeroSkinPendingEquipRequestItemId = pendingEquipItemId;
                GameEvents.SendCustomGameEventToServer("store_equip_item", {
                    item_id: pendingEquipItemId,
                    item_type: "skins"
                });
            }

            RefreshHeroSkinSwitcherState();
            RefreshHeroSkinSwitcherPreviewModel(heroName);
            return;
        }

        ClearLocalHeroSkinSelectionOverrides();
        RefreshHeroSkinSwitcherState();
        RefreshHeroSkinSwitcherPreviewModel(heroName);
    });

    RunHeroSkinSwitcherUpdateLoop();
})();
