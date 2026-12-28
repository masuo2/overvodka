const HeroSkinSwitcherRoot = $.GetContextPanel();
let HeroSkinSwitcherOriginalParent = null;
let HeroSkinSwitcherPanel = null;
let HeroSkinBaseButton = null;
let HeroSkinSpecialButton = null;
let HeroSkinExtraButton = null;
let HeroSkinExtraButtonLabel = null;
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
let OvervodkaFacetSwitcherPanel = null;
let OvervodkaFacetSwitcherButtons = null;
let OvervodkaFacetButtonPanels = {};
let OvervodkaFacetSignature = "";
let OvervodkaFacetHeroName = "";
let OvervodkaFacetPendingName = "";
let OvervodkaFacetPendingToken = 0;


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

        const button = CreateOvervodkaFacetButton(OvervodkaFacetSwitcherButtons, facet, function (button) {
            SelectOvervodkaFacet(heroName, facet.name, button);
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
    HeroSkinExtraButton = HeroSkinSwitcherRoot.FindChildTraverse("HeroSkinExtraButton");
    HeroSkinExtraButtonLabel = HeroSkinSwitcherRoot.FindChildTraverse("HeroSkinExtraButtonLabel");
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
        HeroSkinExtraButton &&
        HeroSkinExtraButtonLabel &&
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

    const activeSkin = GetActiveHeroSkinOption(heroName, localPlayerId);
    if (!activeSkin) {
        ClearHeroSkinSwitcherPreviewModel();
        return;
    }

    heroModelLoadout.style.visibility = "collapse";

    const desiredUnit = activeSkin.previewUnit;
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

function RequestHeroSkinEquip(heroName, itemId) {
    const state = GetOvervodkaUiSharedState();
    if (state.heroSkinSelectionPending) return;
    const requestId = (state.heroSkinSelectionRequestId || 0) + 1;
    state.heroSkinSelectionRequestId = requestId;
    state.heroSkinSelectionPending = { requestId, heroName, itemId };
    if (itemId) {
        GameEvents.SendCustomGameEventToServer("store_equip_item", {
            item_id: itemId, item_type: "skins", request_id: requestId
        });
    } else {
        GameEvents.SendCustomGameEventToServer("store_unequip_item", {
            item_type: "skins", request_id: requestId
        });
    }
}

function ApplyHeroSkinSwitcherSelection(heroName, selection) {
    const config = GetHeroSkinConfig(heroName);
    const localPlayerId = GetOvervodkaLocalPlayerID();
    if (!config || GetOvervodkaUiSharedState().heroSkinSelectionPending) return;

    const itemId = selection === true ? config.itemId : selection || null;
    const option = GetHeroSkinOption(heroName, itemId);
    if (itemId && !option) return;

    SetLocalHeroSkinSelectionOverride(heroName, itemId);
    if (config.pickSoundBase) {
        GameEvents.SendCustomGameEventToServer("hero_skin_switcher_preview_sound", {
            hero_name: heroName,
            preview_special_skin: itemId === config.itemId ? 1 : 0,
            preview_skin_id: itemId || ""
        });
    }

    const equipped = GetHeroSkinOption(heroName, GetEquippedSkinForPlayer(localPlayerId));
    if (option && HasAccessToSpecialHeroSkin(localPlayerId, heroName, itemId) && (!equipped || equipped.itemId !== itemId)) {
        RequestHeroSkinEquip(heroName, itemId);
    } else if (!option && equipped) {
        RequestHeroSkinEquip(heroName, null);
    }

    RefreshHeroSkinSwitcherState();
    RefreshHeroSkinSwitcherPreviewModel(heroName);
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
    const config = GetActiveHeroSkinOption(heroName, playerId);
    if (!config || HasAccessToSpecialHeroSkin(playerId, heroName, config.itemId)) {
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
    const config = GetActiveHeroSkinOption(heroName, playerId);
    const actionState = GetHeroSkinActionState(heroName, playerId);
    if (!config || !actionState || HeroSkinPendingPurchaseItemId) {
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
    // Temporarily hide Error Sans from the pre-match skin selection.
    const shouldShowExtraSkin = shouldShowSkin && !!config.extraSkin && config.extraSkin.itemId !== "skin_15";
    const shouldShowFacets = RefreshOvervodkaFacetSwitcher(heroName, localPlayerId);
    const shouldShowRoot = shouldShowSkin || shouldShowFacets;

    HeroSkinSwitcherPanel.visible = shouldShowSkin;
    HeroSkinSwitcherPanel.SetHasClass("HasExtraSkin", shouldShowExtraSkin);
    HeroSkinExtraButton.visible = shouldShowExtraSkin;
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

    const active = GetActiveHeroSkinOption(heroName, localPlayerId);
    const hasSpecialSkin = !!active && active.itemId === config.itemId;
    const hasSpecialSkinAccess = HasAccessToSpecialHeroSkin(localPlayerId, heroName);
    const pending = !!GetOvervodkaUiSharedState().heroSkinSelectionPending;
    const actionState = GetHeroSkinActionState(heroName, localPlayerId);
    const shouldShowSubscribeButton = !!actionState;

    HeroSkinBaseButtonLabel.text = $.Localize(config.baseLabel);
    HeroSkinSpecialButtonLabel.text = $.Localize(config.specialLabel);
    if (actionState) {
        HeroSkinWarningLabel.text = $.Localize(actionState.warningTextToken);
    } else {
        HideHeroSkinPrimeWarning();
    }

    HeroSkinBaseButton.SetHasClass("IsSelected", !active);
    HeroSkinBaseButton.enabled = !pending;
    HeroSkinSpecialButton.SetHasClass("IsSelected", hasSpecialSkin);
    HeroSkinSpecialButton.enabled = !pending;
    HeroSkinSpecialButton.SetHasClass("IsDisabled", !hasSpecialSkinAccess);
    if (config.extraSkin) {
        const extra = config.extraSkin;
        HeroSkinExtraButtonLabel.text = $.Localize(extra.specialLabel);
        HeroSkinExtraButton.enabled = !pending;
        HeroSkinExtraButton.SetHasClass("IsSelected", !!active && active.itemId === extra.itemId);
        HeroSkinExtraButton.SetHasClass("IsDisabled", !HasAccessToSpecialHeroSkin(localPlayerId, heroName, extra.itemId));
        HeroSkinExtraButton.SetPanelEvent("onactivate", function () {
            if (active && active.itemId === extra.itemId) return;
            PlayHeroSkinSwitcherButtonFeedback(HeroSkinExtraButton);
            ApplyHeroSkinSwitcherSelection(heroName, extra.itemId);
            if (!HasAccessToSpecialHeroSkin(localPlayerId, heroName, extra.itemId)) {
                ShowHeroSkinPrimeWarning("#HeroSkinToggle_NotOwned");
            }
        });
    }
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
        if (!GetActiveHeroSkinOption(heroName, localPlayerId)) {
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
            ShowHeroSkinPrimeWarning(config.accessType === "prime" ? "#HeroSkinToggle_PrimeOnly" : "#HeroSkinToggle_NotOwned");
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
    GameEvents.Subscribe("store_skin_selection_response", function (data) {
        const state = GetOvervodkaUiSharedState();
        const pending = state.heroSkinSelectionPending;
        if (!pending || pending.requestId !== Number(data.request_id)) return;
        state.heroSkinSelectionPending = null;
        ClearLocalHeroSkinSelectionOverrides();
        if (!Number(data.success)) Game.EmitSound("UUI_SOUNDS.NoMoney");
        const heroName = GetHeroSkinSwitcherLocalHeroName();
        if (!Number(data.success)) RestartSansPickMusicForLocalHero(heroName);
        RefreshHeroSkinSwitcherState();
        RefreshHeroSkinSwitcherPreviewModel(heroName);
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
            const heroName = GetHeroSkinSwitcherLocalHeroName();
            if (GetHeroSkinOption(heroName, itemId) && PlayerOwnsSkinItem(GetOvervodkaLocalPlayerID(), itemId)) {
                HeroSkinPendingEquipItemId = null;
                ApplyHeroSkinSwitcherSelection(heroName, itemId);
            }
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
            !!GetHeroSkinOption(heroName, pendingEquipItemId) &&
            inventory &&
            inventory[pendingEquipItemId];

        if (shouldKeepPurchasedPreview) {
            SetLocalHeroSkinSelectionOverride(heroName, pendingEquipItemId);

            if (equippedSkin === pendingEquipItemId) {
                HeroSkinPendingEquipItemId = null;
                    ClearLocalHeroSkinSelectionOverrides();
            } else if (!GetOvervodkaUiSharedState().heroSkinSelectionPending) {
                HeroSkinPendingEquipItemId = null;
                RequestHeroSkinEquip(heroName, pendingEquipItemId);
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
