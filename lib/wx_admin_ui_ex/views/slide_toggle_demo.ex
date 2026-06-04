defmodule WxAdminUiEx.Views.SlideToggleDemo do
  use GenServer
  import Bitwise

  alias WxMaterial.Components.{
    Card,
    Text,
    Row,
    SlideToggle,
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

    state = %{
      widget: panel,
      wx_env: wx_env,
      wifi: true,
      bluetooth: false,
      notifications: true,
      dark_mode: false
    }

    vdom = render_vdom(state)
    root_widget = WxMaterial.UI.mount(vdom, parent: panel, wx_env: wx_env)

    main_sizer = :wxBoxSizer.new(8)
    :wxSizer.add(main_sizer, root_widget, proportion: 1, flag: 8192 ||| 240, border: 20)

    :wxWindow.setSizer(panel, main_sizer)
    :wxWindow.layout(panel)

    {:ok, state}
  end

  defp render_vdom(state) do
    ScrolledWindow.new([proportion: 1], [
      Text.new(content: "Demonstração do Componente Slide Toggle", variant: :headline),
      Text.new(content: "Interruptor on/off visual similar ao <mat-slide-toggle>. Clique para alternar entre os estados.", variant: :caption),

      Card.new([], [
        Text.new(content: "1. Configurações do Sistema", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "Alterna as configurações abaixo para simular um painel de preferências:", variant: :caption),

        SlideToggle.new(
          label: "Wi-Fi",
          checked: state.wifi,
          on_change: fn val -> send(__MODULE__, {:toggle, :wifi, val}) end
        ),
        SlideToggle.new(
          label: "Bluetooth",
          checked: state.bluetooth,
          on_change: fn val -> send(__MODULE__, {:toggle, :bluetooth, val}) end
        ),
        SlideToggle.new(
          label: "Notificações",
          checked: state.notifications,
          on_change: fn val -> send(__MODULE__, {:toggle, :notifications, val}) end
        ),
        SlideToggle.new(
          label: "Modo Escuro",
          checked: state.dark_mode,
          color: {33, 33, 33},
          on_change: fn val -> send(__MODULE__, {:toggle, :dark_mode, val}) end
        )
      ]),

      Card.new([], [
        Text.new(content: "2. Toggles com Cores Personalizadas", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "É possível customizar a cor do toggle quando ativo:", variant: :caption),

        Row.new([], [
          SlideToggle.new(label: "Vermelho", checked: true, color: {211, 47, 47}),
          SlideToggle.new(label: "Verde", checked: true, color: {56, 142, 60}),
          SlideToggle.new(label: "Azul", checked: true, color: {25, 118, 210}),
          SlideToggle.new(label: "Laranja", checked: false, color: {245, 124, 0})
        ])
      ]),

      Card.new([], [
        Text.new(content: "3. Estado Desabilitado", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "Toggles podem ser desabilitados para impedir interação:", variant: :caption),

        Row.new([], [
          SlideToggle.new(label: "Desabilitado ON", checked: true, disabled: true),
          SlideToggle.new(label: "Desabilitado OFF", checked: false, disabled: true)
        ])
      ])
    ])
  end

  @impl true
  def handle_call(:get_widget, _from, state) do
    {:reply, state.widget, state}
  end

  @impl true
  def handle_info({:toggle, key, val}, state) do
    {:noreply, %{state | key => val}}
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
