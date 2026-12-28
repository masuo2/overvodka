function CreateOvervodkaFacetButton(parent, facet, onSelect) {
    const colors = {red: "Red", green: "Green", blue: "Blue", purple: "Purple", yellow: "Yellow"};
    const button = $.CreatePanel("Button", parent, "");
    button.AddClass("OvervodkaFacetButton");
    button.AddClass("FacetColor" + (colors[String(facet.color || "").toLowerCase()] || "Gray"));
    button.AddClass("FacetGradient" + Math.max(0, Math.min(3, Number(facet.gradient_id) || 0)));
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
    button.SetPanelEvent("onactivate", function () { onSelect(button); });
    button.SetPanelEvent("onmouseover", function () {
        $.DispatchEvent("DOTAShowTextTooltip", button, $.Localize("#DOTA_Tooltip_Facet_" + facet.name + "_Description"));
    });
    button.SetPanelEvent("onmouseout", function () { $.DispatchEvent("DOTAHideTextTooltip"); });
    return button;
}
