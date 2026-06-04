defmodule WxAdminUiEx.Views.ListDemo do
  @moduledoc """
  Demonstração dos componentes List, ListItem, NavList, ActionList, SelectionList e ListOption.
  """
  use GenServer
  import Bitwise

  alias WxMaterial.Components.{
    Card,
    Text,
    List,
    ListItem,
    ListItemTitle,
    ListItemLine,
    ListItemMeta,
    ListItemAvatar,
    ListItemIcon,
    ActionList,
    SelectionList,
    ListOption,
    Icon,
    ScrolledWindow
  }

  def start_link(opts) do
    GenServer.start_link(__MODULE__, opts, name: __MODULE__)
  end

  @impl true
  def init(opts) do
    parent = Keyword.fetch!(opts, :parent)
    wx_env = Keyword.fetch!(opts, :wx_env)
    :wx.set_env(wx_env)

    panel = :wxPanel.new(parent)
    :wxWindow.setBackgroundColour(panel, {245, 245, 245})

    sizer = :wxBoxSizer.new(8) # wxVERTICAL
    :wxWindow.setSizer(panel, sizer)

    state = %{
      widget: panel,
      sizer: sizer,
      wx_env: wx_env,
      selected_pizzas: ["calabresa"],
      last_action: nil
    }

    update_ui(state)

    {:ok, state}
  end

  defp update_ui(state) do
    :wxWindow.freeze(state.widget)
    :wxSizer.clear(state.sizer, delete_windows: true)

    vdom = render_vdom(state)
    root_widget = WxMaterial.UI.mount(vdom, parent: state.widget, wx_env: state.wx_env)

    :wxSizer.add(state.sizer, root_widget, proportion: 1, flag: 8192 ||| 240, border: 20)

    :wxWindow.layout(state.widget)
    :wxWindow.thaw(state.widget)
  end

  defp render_vdom(state) do
    ScrolledWindow.new([proportion: 1], [
      Text.new(content: "Demonstração do Componente List", variant: :headline),
      Text.new(content: "Visualizações de listas formatadas para textos simples, múltiplos itens selecionáveis, ações e links.", variant: :caption),

      # 1. Lista Simples e Multi-linha
      Card.new([], [
        Text.new(content: "1. Lista Detalhada (Multi-line e Avatar)", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "Listas com avatares à esquerda, textos em múltiplas linhas e metadados à direita.", variant: :caption),

        List.new([], [
          ListItem.new([], [
            ListItemAvatar.new(content: "🧔"),
            ListItemTitle.new(content: "Filipe Silva"),
            ListItemLine.new(content: "Engenheiro de Software -- Disponível para reuniões hoje."),
            ListItemMeta.new([], [Text.new(content: "14:30")])
          ]),
          ListItem.new([], [
            ListItemAvatar.new(content: "👩"),
            ListItemTitle.new(content: "Gabriela Souza"),
            ListItemLine.new(content: "Gerente de Design -- Revisão dos mockups do card concluída."),
            ListItemMeta.new([], [Text.new(content: "Ontem")])
          ])
        ])
      ]),

      # 2. Lista de Ações (Action List)
      Card.new([], [
        Text.new(content: "2. Lista de Ações (Action List)", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "Itens que agem como botões de ação.", variant: :caption),

        ActionList.new([], [
          ListItem.new([on_click: fn -> send(__MODULE__, {:run_action, "Salvar"}) end], [
            ListItemIcon.new([], [Icon.new(name: "add", color: {33, 150, 243})]),
            ListItemTitle.new(content: "Adicionar Novo Registro")
          ]),
          ListItem.new([on_click: fn -> send(__MODULE__, {:run_action, "Excluir"}) end], [
            ListItemIcon.new([], [Icon.new(name: "delete", color: {211, 47, 47})]),
            ListItemTitle.new(content: "Limpar Banco de Dados")
          ])
        ]),

        if state.last_action do
          Text.new(content: "Ação Executada: #{state.last_action}", variant: :body, foreground_colour: {76, 175, 80})
        else
          Text.new(content: "Nenhuma ação executada ainda.", variant: :caption)
        end
      ]),

      # 3. Lista de Seleção (Selection List)
      Card.new([], [
        Text.new(content: "3. Lista de Seleção Múltipla", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "Permite marcar múltiplos itens de forma interativa. Itens selecionados ganham destaque visual.", variant: :caption),

        SelectionList.new([
          multiple: true,
          selected_values: state.selected_pizzas,
          on_selection_change: fn selected -> send(__MODULE__, {:pizzas_changed, selected}) end
        ], [
          ListOption.new([value: "margarita"], [
            ListItemTitle.new(content: "Margarita"),
            ListItemLine.new(content: "Molho, mussarela, tomate e manjericão")
          ]),
          ListOption.new([value: "calabresa"], [
            ListItemTitle.new(content: "Calabresa"),
            ListItemLine.new(content: "Molho, calabresa fatiada e cebola")
          ]),
          ListOption.new([value: "quatro_queijos"], [
            ListItemTitle.new(content: "Quatro Queijos"),
            ListItemLine.new(content: "Mussarela, provolone, gorgonzola e catupiry")
          ])
        ]),

        Text.new(content: "Selecionados: #{Enum.join(state.selected_pizzas, ", ")}", variant: :body)
      ])
    ])
  end

  @impl true
  def handle_call(:get_widget, _from, state) do
    {:reply, state.widget, state}
  end

  @impl true
  def handle_info({:run_action, action}, state) do
    state = %{state | last_action: action}
    update_ui(state)
    {:noreply, state}
  end

  @impl true
  def handle_info({:pizzas_changed, selected}, state) do
    state = %{state | selected_pizzas: selected}
    update_ui(state)
    {:noreply, state}
  end

  @impl true
  def handle_info({:wx, _, _, _, _} = raw_event, state) do
    WxMaterial.UI.dispatch_event(raw_event)
    {:noreply, state}
  end

  def handle_info(_msg, state) do
    {:noreply, state}
  end
end
