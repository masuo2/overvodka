"use strict";

var Donate = {};

(function () {
    const products = [
        { id: "coins_500", type: "coins", name: "#Donate_Product_coins_500", priceRu: "99 ₽", priceEn: "$1.32", discount: 0, image: "file://{images}/custom_game/donate/500_coins.png" },
        { id: "coins_2500", type: "coins", name: "#Donate_Product_coins_2500", priceRu: "399 ₽", priceEn: "$5.32", discount: 19, image: "file://{images}/custom_game/donate/2500_coins.png" },
        { id: "coins_6000", type: "coins", name: "#Donate_Product_coins_6000", priceRu: "699 ₽", priceEn: "$9.32", discount: 41, image: "file://{images}/custom_game/donate/6000_coins.png" },
        { id: "coins_20000", type: "coins", name: "#Donate_Product_coins_20000", priceRu: "1999 ₽", priceEn: "$26.65", discount: 50, image: "file://{images}/custom_game/donate/20000_coins.png" },
        { id: "prime_7d", type: "prime", name: "#Donate_Product_prime_7d", priceRu: "99 ₽", priceEn: "$1.32", discount: 0, image: "file://{images}/custom_game/donate/prime_7.png" },
        { id: "prime_30d", type: "prime", name: "#Donate_Product_prime_30d", priceRu: "199 ₽", priceEn: "$2.65", discount: 53, image: "file://{images}/custom_game/donate/prime_30.png" },
        { id: "prime_90d", type: "prime", name: "#Donate_Product_prime_90d", priceRu: "499 ₽", priceEn: "$6.65", discount: 61, image: "file://{images}/custom_game/donate/prime_90.png" },
        { id: "prime_180d", type: "prime", name: "#Donate_Product_prime_180d", priceRu: "899 ₽", priceEn: "$11.99", discount: 65, image: "file://{images}/custom_game/donate/prime_180.png" }
    ];
    const primePreviewUnits = [
        "dark_drun_loadout",
        "sans_arcana_loadout",
        "invincible_arcana_loadout",
        "macan_arcana_preview"
    ];

    let initialized = false;
    let category = "all";

    function IsEnglish() {
        return String($.Language() || "").toLowerCase() === "english";
    }

    function ProductUrl(product) {
        return "https://overvodka.com/donate?category=" + product.type + "&product=" + product.id;
    }

    function ProductPrice(product) {
        return IsEnglish() ? product.priceEn : product.priceRu;
    }

    function CreatePreviewScene(product) {
        const visual = $("#DonatePreviewVisual");
        visual.RemoveAndDeleteChildren();

        const previewUnit = product.type === "coins"
            ? "hamster_coin_preview"
            : primePreviewUnits[Math.floor(Math.random() * primePreviewUnits.length)];
        const scene = $.CreatePanel("DOTAScenePanel", visual, "", {
            unit: previewUnit,
            renderdeferred: "false",
            antialias: "true",
            particleonly: "false",
            allowrotation: product.type === "prime" ? "true" : "false",
            drawbackground: "false"
        });
        scene.AddClass("DonatePreviewScene");
        scene.AddClass(previewUnit);
        scene.hittest = product.type === "prime";
    }

    function CreateProductCard(product) {
        const panel = $.CreatePanel("Panel", $("#DonateItems"), "DonateItem_" + product.id);
        panel.BLoadLayoutSnippet("DonateItem");
        panel.SetAttributeString("donate_type", product.type);
        panel.FindChildTraverse("DonateItemImage").SetImage(product.image);
        panel.FindChildTraverse("DonateItemType").text = product.type === "coins" ? "HAMSTER COINS" : "OVERVODKA PRIME";
        panel.FindChildTraverse("DonateItemName").text = $.Localize(product.name);
        panel.FindChildTraverse("DonateItemPrice").text = ProductPrice(product);

        const benefit = panel.FindChildTraverse("DonateBenefit");
        benefit.text = "-" + product.discount + "%";
        benefit.SetHasClass("Hidden", product.discount <= 0);

        panel.FindChildTraverse("DonateItemButton").SetPanelEvent("onactivate", function () {
            Donate.ShowPreview(product);
        });
    }

    Donate.Initialize = function () {
        if (!initialized) {
            initialized = true;
            for (let i = 0; i < products.length; i++) {
                CreateProductCard(products[i]);
            }
        }
        Donate.SwitchCategory(category);
    };

    Donate.SwitchCategory = function (nextCategory) {
        category = nextCategory === "coins" || nextCategory === "prime" ? nextCategory : "all";
        const buttons = {
            all: $("#DonateTab_All"),
            coins: $("#DonateTab_Coins"),
            prime: $("#DonateTab_Prime")
        };
        for (const name in buttons) {
            buttons[name].SetHasClass("Selected", name === category);
        }

        const container = $("#DonateItems");
        for (let i = 0; i < container.GetChildCount(); i++) {
            const item = container.GetChild(i);
            item.visible = category === "all" || item.GetAttributeString("donate_type", "") === category;
        }
    };

    Donate.ShowPreview = function (product) {
        const overlay = $("#DonatePreviewOverlay");
        CreatePreviewScene(product);
        $("#DonatePreviewName").text = $.Localize(product.name);
        $("#DonatePreviewPrice").text = ProductPrice(product);
        $("#DonatePreviewUrl").text = "overvodka.com/donate";
        $("#DonatePreviewOpen").SetPanelEvent("onactivate", function () {
            $.DispatchEvent("ExternalBrowserGoToURL", ProductUrl(product));
        });
        overlay.SetHasClass("Visible", true);
        Game.EmitSound("ui_generic_button_click");
    };

    Donate.HidePreview = function () {
        $("#DonatePreviewOverlay").SetHasClass("Visible", false);
    };
})();
