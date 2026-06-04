defmodule WxAdminUiEx.Views.ToolbarDemo do
  use GenServer
  import Bitwise

  alias WxMaterial.Components.{
    Card,
    Text,
    Button,
    Toolbar,
    ToolbarTitle,
    ToolbarSpacer,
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

    state = %{widget: panel, wx_env: wx_env}

    vdom = render_vdom(state)
    root_widget = WxMaterial.UI.mount(vdom, parent: panel, wx_env: wx_env)

    main_sizer = :wxBoxSizer.new(8)
    :wxSizer.add(main_sizer, root_widget, proportion: 1, flag: 8192 ||| 240, border: 20)

    :wxWindow.setSizer(panel, main_sizer)
    :wxWindow.layout(panel)

    {:ok, state}
  end

  defp render_vdom(_state) do
    ScrolledWindow.new([proportion: 1], [
      Text.new(content: "Demonstração do Componente Toolbar", variant: :headline),
      Text.new(content: "Barra de ferramentas superior estilo Material Design. Similar ao <mat-toolbar>.", variant: :caption),

      Card.new([], [
        Text.new(content: "1. Toolbar Simples", variant: :body, foreground_colour: {74, 10, 24}),
        Toolbar.new([], [
          ToolbarTitle.new(content: "Meu Aplicativo")
        ])
      ]),

      Card.new([], [
        Text.new(content: "2. Toolbar com Ações", variant: :body, foreground_colour: {74, 10, 24}),
        Toolbar.new([color: {33, 33, 33}], [
          ToolbarTitle.new(content: "Sistema ERP"),
          ToolbarSpacer.new([]),
          Button.new(label: "Salvar"),
          Button.new(label: "Cancelar")
        ])
      ]),

      Card.new([], [
        Text.new(content: "3. Toolbar Colorida", variant: :body, foreground_colour: {74, 10, 24}),
        Toolbar.new([color: {25, 118, 210}], [
          ToolbarTitle.new(content: "Módulo de Vendas", font_size: 14)
        ])
      ])
    ])
  end

  @impl true
  def handle_call(:get_widget, _from, state) do
    {:reply, state.widget, state}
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
