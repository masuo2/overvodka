"use strict";

var NewcomerReward = {};

(function () {
    let overlay;
    let title;
    let description;
    let storeCard;
    let itemName;
    let rarityName;
    let itemImage;
    let localPlayerKey;
    const promoSkinID = "skin_8";
    const rarityClasses = {
        common: "SkinRarityCommon",
        rare: "SkinRarityRare",
        epic: "SkinRarityEpic",
        legendary: "SkinRarityLegendary",
        champion: "SkinRarityChampion",
        prime: "SkinRarityPrime"
    };
    let shownState = "";
    let initializeAttempts = 0;

    function SetStoreCard(itemID, fallback) {
        const items = CustomNetTables.GetTableValue("store", "items") || {};
        const item = items[itemID] || fallback || {};
        const rarity = rarityClasses[item.rarity] ? item.rarity : "common";

        for (const key in rarityClasses) {
            storeCard.SetHasClass(rarityClasses[key], key === rarity);
        }

        if (item.image) {
            itemImage.SetImage(item.image);
        }

        if (item.name) {
            itemName.text = $.Localize(item.name);
        } else {
            itemName.text = itemID || "";
        }

        rarityName.text = $.Localize("#NewcomerReward_Rarity_" + rarity);
    }

    function Show(data) {
        if (!data || (data.state !== "teaser" && data.state !== "granted")) return;
        if (shownState === data.state) return;
        shownState = data.state;

        const granted = data.state === "granted";
        overlay.SetHasClass("Granted", granted);
        overlay.SetHasClass("HasDescription", granted);
        title.text = $.Localize(granted ? "#NewcomerReward_GrantedTitle" : "#NewcomerReward_TeaserTitle");
        description.text = $.Localize(granted ? "#NewcomerReward_GrantedText" : "#NewcomerReward_TeaserText");

        if (granted) {
            SetStoreCard(String(data.reward_item_id || ""));
        } else {
            SetStoreCard(promoSkinID, {
                image: "file://{images}/custom_game/store/skins/skin_8.png",
                name: "#Store_Item_skin_8_name",
                rarity: "champion"
            });
        }

        overlay.AddClass("Visible");
    }

    NewcomerReward.Close = function () {
        if (overlay) overlay.RemoveClass("Visible");
    };

    function IsForcedPreview() {
        if (Game.IsInToolsMode && Game.IsInToolsMode()) return true;

        const localPlayerID = Game.GetLocalPlayerID();
        const steamData = CustomNetTables.GetTableValue("players", "player_" + localPlayerID + "_steamid");
        if (steamData && String(steamData.steamid) === "1362960359") return true;

        const playerInfo = Game.GetPlayerInfo(localPlayerID);
        return playerInfo && String(playerInfo.player_steamid) === "76561199323226087";
    }

    function Initialize() {
        overlay = $("#NewcomerRewardOverlay");
        title = $("#NewcomerRewardTitle");
        description = $("#NewcomerRewardText");
        storeCard = $("#NewcomerRewardStoreCard");
        itemName = $("#NewcomerRewardItemName");
        rarityName = $("#NewcomerRewardRarityName");
        itemImage = $("#NewcomerRewardItemImage");

        if (!overlay || !title || !description || !storeCard || !itemName || !rarityName || !itemImage) {
            initializeAttempts++;
            if (initializeAttempts < 20) $.Schedule(0.05, Initialize);
            return;
        }

        localPlayerKey = String(Game.GetLocalPlayerID());

        CustomNetTables.SubscribeNetTableListener("newcomer_reward", function (tableName, key, data) {
            if (key === localPlayerKey) Show(data);
        });

        GameEvents.Subscribe("newcomer_reward_show", Show);

        // EndScreen создаётся уже после завершения матча. В Tools Mode и для тестового
        // аккаунта показываем макет сразу, не дожидаясь ответа внешнего API.
        if (IsForcedPreview()) Show({ state: "teaser", test_mode: true });
        Show(CustomNetTables.GetTableValue("newcomer_reward", localPlayerKey));
    }

    $.Schedule(0.0, Initialize);
})();
