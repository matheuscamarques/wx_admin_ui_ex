defmodule WxAdminUiEx.Views.DividerDemo do
  @moduledoc """
  Demonstração do componente Divider (horizontal, vertical, inset).
  """
  use GenServer
  import Bitwise

  alias WxMaterial.Components.{
    Card,
    Text,
    Row,
    Divider,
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
      wx_env: wx_env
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

  defp render_vdom(_state) do
    ScrolledWindow.new([proportion: 1], [
      Text.new(content: "Demonstração do Componente Divider", variant: :headline),
      Text.new(content: "O divider separa conteúdos visualmente em seções com opções de orientação horizontal, vertical e inset.", variant: :caption),

      # 1. Divisor Simples
      Card.new([], [
        Text.new(content: "1. Divisor Horizontal Simples", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "Divisor padrão que preenche a largura do container.", variant: :caption),
        Text.new(content: "Texto acima do divisor"),
        Divider.new(),
        Text.new(content: "Texto abaixo do divisor")
      ]),

      # 2. Divisor Inset
      Card.new([], [
        Text.new(content: "2. Divisor Inset", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "Divisor horizontal com recuo à esquerda (ideal para alinhar com avatares/ícones).", variant: :caption),
        Text.new(content: "Visualiza o recuo na linha abaixo:", variant: :caption),
        Divider.new(inset: true)
      ]),

      # 3. Divisor Vertical
      Card.new([], [
        Text.new(content: "3. Divisor Vertical", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "Ideal para separar elementos alinhados horizontalmente em uma linha.", variant: :caption),
        Row.new([], [
          Text.new(content: "Opção A"),
          Divider.new(vertical: true),
          Text.new(content: "Opção B"),
          Divider.new(vertical: true),
          Text.new(content: "Opção C")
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
