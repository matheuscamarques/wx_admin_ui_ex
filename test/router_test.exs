defmodule WxAdminUiEx.RouterTest do
  use ExUnit.Case, async: true

  alias WxAdminUiEx.Router

  test "routes/0 returns the list of registered routes" do
    routes = Router.routes()
    assert is_list(routes)
    assert length(routes) >= 2

    home_route = Enum.find(routes, &(&1.id == :home))
    assert home_route.label == "Dashboard"
    assert home_route.module == WxAdminUiEx.Views.Dashboard

    cadastro_pf_route = Enum.find(routes, &(&1.id == :cadastro_pf))
    assert cadastro_pf_route.label == "Cadastro PF"
    assert cadastro_pf_route.module == WxAdminUiEx.Views.CadastroPf

    demo_route = Enum.find(routes, &(&1.id == :autocomplete_demo))
    assert demo_route.label == "Autocomplete Demo"
    assert demo_route.module == WxAdminUiEx.Views.AutocompleteDemo

    badge_route = Enum.find(routes, &(&1.id == :badge_demo))
    assert badge_route.label == "Badge Demo"
    assert badge_route.module == WxAdminUiEx.Views.BadgeDemo

    bottom_sheet_route = Enum.find(routes, &(&1.id == :bottom_sheet_demo))
    assert bottom_sheet_route.label == "Bottom Sheet Demo"
    assert bottom_sheet_route.module == WxAdminUiEx.Views.BottomSheetDemo

    button_route = Enum.find(routes, &(&1.id == :button_demo))
    assert button_route.label == "Button Demo"
    assert button_route.module == WxAdminUiEx.Views.ButtonDemo

    button_toggle_route = Enum.find(routes, &(&1.id == :button_toggle_demo))
    assert button_toggle_route.label == "Button Toggle Demo"
    assert button_toggle_route.module == WxAdminUiEx.Views.ButtonToggleDemo

    card_route = Enum.find(routes, &(&1.id == :card_demo))
    assert card_route.label == "Card Demo"
    assert card_route.module == WxAdminUiEx.Views.CardDemo
  end

  test "dispatch/3 returns not found error for non-registered routes" do
    assert Router.dispatch(:non_existent_route, nil, nil) == {:error, :not_found}
  end
end
