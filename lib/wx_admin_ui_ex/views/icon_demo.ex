defmodule WxAdminUiEx.Views.IconDemo do
  @moduledoc """
  Demonstração do componente Icon (mat-icon) com tamanhos, cores e mapeamento de ligaduras Unicode de alta fidelidade.
  """
  use GenServer
  import Bitwise

  alias WxMaterial.Components.{
    Card,
    Text,
    Row,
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
      Text.new(content: "Demonstração do Componente Icon", variant: :headline),
      Text.new(content: "Os ícones do Material Design facilitam o uso de gráficos vetoriais legíveis para ações e status.", variant: :caption),

      # 1. Ícones Básicos (Ligaduras)
      Card.new([], [
        Text.new(content: "1. Ligaduras e Ícones Comuns", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "Exemplos de ícones comuns do Material Design mapeados nativamente.", variant: :caption),

        Row.new([], [
          Icon.new(name: "home"),
          Icon.new(name: "search"),
          Icon.new(name: "settings"),
          Icon.new(name: "add"),
          Icon.new(name: "delete"),
          Icon.new(name: "email")
        ])
      ]),

      # 2. Variações de Tamanho
      Card.new([], [
        Text.new(content: "2. Escala de Tamanhos", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "Os ícones podem ser escalados usando a propriedade :size.", variant: :caption),

        Row.new([], [
          Icon.new(name: "star", size: 10),
          Icon.new(name: "star", size: 14),
          Icon.new(name: "star", size: 18),
          Icon.new(name: "star", size: 24),
          Icon.new(name: "star", size: 32)
        ])
      ]),

      # 3. Variações de Cores
      Card.new([], [
        Text.new(content: "3. Aplicação de Cores", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "Ícones coloridos para representar estados como avisos, erros, informações ou sucesso.", variant: :caption),

        Row.new([], [
          Icon.new(name: "info", size: 20, color: {33, 150, 243}),       # Azul info
          Icon.new(name: "warning", size: 20, color: {255, 152, 0}),     # Laranja aviso
          Icon.new(name: "error", size: 20, color: {211, 47, 47}),       # Vermelho erro
          Icon.new(name: "thumb_up", size: 20, color: {76, 175, 80})     # Verde sucesso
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
