defmodule WxAdminUiEx.Router do
  @moduledoc """
  Centralizador de rotas da aplicação.
  Define as telas disponíveis, seus títulos no menu e os módulos responsáveis.
  """

  @doc """
  Retorna a lista de rotas registradas no menu lateral.
  No futuro, você pode adicionar chaves como `icon` ou `permission_level` aqui.
  """
  def routes do
    [
      %{id: :home, label: "Dashboard", module: WxAdminUiEx.Views.Dashboard},
      %{id: :cadastro_pf, label: "Cadastro PF", module: WxAdminUiEx.Views.CadastroPf},
      %{id: :autocomplete_demo, label: "Autocomplete Demo", module: WxAdminUiEx.Views.AutocompleteDemo},
      %{id: :badge_demo, label: "Badge Demo", module: WxAdminUiEx.Views.BadgeDemo},
      %{id: :bottom_sheet_demo, label: "Bottom Sheet Demo", module: WxAdminUiEx.Views.BottomSheetDemo},
      %{id: :button_demo, label: "Button Demo", module: WxAdminUiEx.Views.ButtonDemo},
      %{id: :button_toggle_demo, label: "Button Toggle Demo", module: WxAdminUiEx.Views.ButtonToggleDemo},
      %{id: :card_demo, label: "Card Demo", module: WxAdminUiEx.Views.CardDemo},
      %{id: :checkbox_demo, label: "Checkbox Demo", module: WxAdminUiEx.Views.CheckboxDemo},
      %{id: :chips_demo, label: "Chips Demo", module: WxAdminUiEx.Views.ChipsDemo},
      %{id: :datepicker_demo, label: "Datepicker Demo", module: WxAdminUiEx.Views.DatePickerDemo},
      %{id: :dialog_demo, label: "Dialog Demo", module: WxAdminUiEx.Views.DialogDemo},
      %{id: :divider_demo, label: "Divider Demo", module: WxAdminUiEx.Views.DividerDemo},
      %{id: :expansion_panel_demo, label: "Expansion Panel Demo", module: WxAdminUiEx.Views.ExpansionPanelDemo},
      %{id: :form_field_demo, label: "Form Field Demo", module: WxAdminUiEx.Views.FormFieldDemo},
      %{id: :grid_list_demo, label: "Grid List Demo", module: WxAdminUiEx.Views.GridListDemo},
      %{id: :icon_demo, label: "Icon Demo", module: WxAdminUiEx.Views.IconDemo},
      %{id: :list_demo, label: "List Demo", module: WxAdminUiEx.Views.ListDemo},
      %{id: :menu_demo, label: "Menu Demo", module: WxAdminUiEx.Views.MenuDemo},
      %{id: :paginator_demo, label: "Paginator Demo", module: WxAdminUiEx.Views.PaginatorDemo},
      %{id: :progress_bar_demo, label: "Progress Bar Demo", module: WxAdminUiEx.Views.ProgressBarDemo},
      %{id: :progress_spinner_demo, label: "Progress Spinner Demo", module: WxAdminUiEx.Views.ProgressSpinnerDemo},
      %{id: :radio_button_demo, label: "Radio Button Demo", module: WxAdminUiEx.Views.RadioButtonDemo},
      %{id: :slide_toggle_demo, label: "Slide Toggle Demo", module: WxAdminUiEx.Views.SlideToggleDemo},
      %{id: :slider_demo, label: "Slider Demo", module: WxAdminUiEx.Views.SliderDemo},
      %{id: :snack_bar_demo, label: "Snack Bar Demo", module: WxAdminUiEx.Views.SnackBarDemo},
      %{id: :toolbar_demo, label: "Toolbar Demo", module: WxAdminUiEx.Views.ToolbarDemo},
      %{id: :table_demo, label: "Table Demo", module: WxAdminUiEx.Views.TableDemo},
      %{id: :tabs_demo, label: "Tabs Demo", module: WxAdminUiEx.Views.TabsDemo},
      %{id: :stepper_demo, label: "Stepper Demo", module: WxAdminUiEx.Views.StepperDemo},
      %{id: :tooltip_demo, label: "Tooltip Demo", module: WxAdminUiEx.Views.TooltipDemo}
      # %{id: :relatorios, label: "Relatórios", module: WxAdminUiEx.Views.Relatorios}
    ]
  end

  @doc """
  Interpretador da rota. Recebe o ID e instancia o componente visual correto.
  Semelhante ao Dispatch do Phoenix.
  """
  def dispatch(route_id, parent, wx_env) do
    route = Enum.find(routes(), fn r -> r.id == route_id end)

    if route do
      # Chama o start_link padronizado que todas as suas Views possuem
      {:ok, view_pid} = route.module.start_link(parent: parent, wx_env: wx_env)
      
      # Extrai o widget bruto do WxWidgets para que o MainApp possa colocá-lo no Sizer
      view_widget = GenServer.call(view_pid, :get_widget)
      
      {:ok, view_pid, view_widget}
    else
      {:error, :not_found}
    end
  end
end
