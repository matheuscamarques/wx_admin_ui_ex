defmodule WxAdminUiEx.Views.SliderDemo do
  use GenServer
  import Bitwise

  alias WxMaterial.Components.{
    Card,
    Text,
    Slider,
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
      basic_val: 50,
      range_min: 0,
      range_max: 100,
      discrete_val: 25,
      colored_val: 75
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
      Text.new(content: "Demonstração do Componente Slider", variant: :headline),
      Text.new(content: "Seletor de valor numérico por intervalo. Similar ao <mat-slider> e <input type=\"range\">.", variant: :caption),

      Card.new([], [
        Text.new(content: "1. Slider Básico", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "Valor atual: #{state.basic_val}", variant: :caption),

        Slider.new([
          min: 0,
          max: 100,
          value: state.basic_val,
          label: "Volume",
          on_change: fn val -> send(__MODULE__, {:basic, val}) end
        ])
      ]),

      Card.new([], [
        Text.new(content: "2. Slider com Range Personalizado", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "Valor atual: #{state.range_min} - #{state.range_max}", variant: :caption),

        Slider.new([
          min: -50,
          max: 50,
          value: state.range_min,
          label: "Temperatura",
          step: 5,
          on_change: fn val -> send(__MODULE__, {:range, val}) end
        ])
      ]),

      Card.new([], [
        Text.new(content: "3. Slider Discreto (com rótulo visível)", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "Valor atual: #{state.discrete_val}", variant: :caption),

        Slider.new([
          min: 0,
          max: 10,
          value: state.discrete_val,
          label: "Avaliação",
          discrete: true,
          show_ticks: true,
          step: 1,
          on_change: fn val -> send(__MODULE__, {:discrete, val}) end
        ])
      ]),

      Card.new([], [
        Text.new(content: "4. Sliders lado a lado", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "Múltiplos sliders independentes:", variant: :caption),

        Slider.new([
          min: 0,
          max: 100,
          value: state.colored_val,
          on_change: fn val -> send(__MODULE__, {:colored, val}) end
        ])
      ])
    ])
  end

  @impl true
  def handle_call(:get_widget, _from, state) do
    {:reply, state.widget, state}
  end

  @impl true
  def handle_info({:basic, val}, state) do
    {:noreply, %{state | basic_val: val}}
  end

  @impl true
  def handle_info({:range, val}, state) do
    state = %{state | range_min: val}
    {:noreply, state}
  end

  @impl true
  def handle_info({:discrete, val}, state) do
    {:noreply, %{state | discrete_val: val}}
  end

  @impl true
  def handle_info({:colored, val}, state) do
    {:noreply, %{state | colored_val: val}}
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
