defmodule WxAdminUiEx.Views.MenuDemo do
  @moduledoc """
  Demonstração dos componentes Menu, MenuItem, MenuSeparator e MenuTrigger (matMenuTriggerFor).
  """
  use GenServer
  import Bitwise

  alias WxMaterial.Components.{
    Card,
    Text,
    Row,
    Button,
    Menu,
    MenuItem,
    MenuSeparator,
    MenuTrigger,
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
      selected_item: nil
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
      Text.new(content: "Demonstração do Componente Menu", variant: :headline),
      Text.new(content: "Os menus flutuantes exibem opções contextuais vinculadas a botões de gatilho.", variant: :caption),

      # 1. Menu Básico
      Card.new([], [
        Text.new(content: "1. Menu Flutuante Básico", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "Exibe itens simples com ações de clique separadas por linhas divisórias.", variant: :caption),

        Row.new([], [
          MenuTrigger.new([
            menu: Menu.new([], [
              MenuItem.new([label: "Perfil do Usuário", on_click: fn -> send(__MODULE__, {:select_item, "Perfil do Usuário"}) end]),
              MenuItem.new([label: "Configurações", on_click: fn -> send(__MODULE__, {:select_item, "Configurações"}) end]),
              MenuSeparator.new(),
              MenuItem.new([label: "Sair da Conta", on_click: fn -> send(__MODULE__, {:select_item, "Sair da Conta"}) end])
            ])
          ], [
            Button.new(label: "Abrir Opções de Conta", appearance: :filled)
          ])
        ])
      ]),

      # 2. Menus Aninhados (Submenus)
      Card.new([], [
        Text.new(content: "2. Menus Aninhados (Sub-menus)", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "Material Design suporta submenus aninhados recursivamente para opções ramificadas.", variant: :caption),

        Row.new([], [
          MenuTrigger.new([
            menu: Menu.new([], [
              MenuItem.new([label: "Vertebrados"], [
                MenuItem.new([label: "Peixes", on_click: fn -> send(__MODULE__, {:select_item, "Peixes"}) end]),
                MenuItem.new([label: "Anfíbios", on_click: fn -> send(__MODULE__, {:select_item, "Anfíbios"}) end]),
                MenuItem.new([label: "Aves", on_click: fn -> send(__MODULE__, {:select_item, "Aves"}) end]),
                MenuItem.new([label: "Mamíferos", on_click: fn -> send(__MODULE__, {:select_item, "Mamíferos"}) end])
              ]),
              MenuItem.new([label: "Invertebrados"], [
                MenuItem.new([label: "Insetos", on_click: fn -> send(__MODULE__, {:select_item, "Insetos"}) end]),
                MenuItem.new([label: "Aracnídeos", on_click: fn -> send(__MODULE__, {:select_item, "Aracnídeos"}) end])
              ])
            ])
          ], [
            Button.new(label: "Classificação de Animais", appearance: :outlined)
          ])
        ]),

        if state.selected_item do
          Text.new(content: "Item Selecionado: #{state.selected_item}", variant: :body, foreground_colour: {33, 150, 243})
        else
          Text.new(content: "Nenhuma opção selecionada.", variant: :caption)
        end
      ])
    ])
  end

  @impl true
  def handle_call(:get_widget, _from, state) do
    {:reply, state.widget, state}
  end

  @impl true
  def handle_info({:select_item, item}, state) do
    state = %{state | selected_item: item}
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
