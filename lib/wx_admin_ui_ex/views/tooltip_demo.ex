defmodule WxAdminUiEx.Views.TooltipDemo do
  use GenServer
  import Bitwise

  alias WxMaterial.Components.{
    Card,
    Text,
    Button,
    Tooltip,
    Row,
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

    vdom = render_vdom()
    root_widget = WxMaterial.UI.mount(vdom, parent: panel, wx_env: wx_env)

    main_sizer = :wxBoxSizer.new(8)
    :wxSizer.add(main_sizer, root_widget, proportion: 1, flag: 8192 ||| 240, border: 20)

    :wxWindow.setSizer(panel, main_sizer)
    :wxWindow.layout(panel)

    {:ok, state}
  end

  defp render_vdom do
    ScrolledWindow.new([proportion: 1], [
      Text.new(content: "Demonstração do Componente Tooltip", variant: :headline),
      Text.new(content: "Dicas de contexto ao passar o mouse. Similar ao <matTooltip>.", variant: :caption),

      Card.new([title: "Posições do Tooltip"], [
        Row.new([], [
          Tooltip.new([text: "Salvar alterações (acima)", position: :above], [Button.new(label: "Acima")]),
          Tooltip.new([text: "Salvar alterações (abaixo)", position: :below], [Button.new(label: "Abaixo")]),
          Tooltip.new([text: "Salvar alterações (esquerda)", position: :left], [Button.new(label: "Esquerda")]),
          Tooltip.new([text: "Salvar alterações (direita)", position: :right], [Button.new(label: "Direita")])
        ])
      ]),

      Card.new([title: "Tooltip Customizado"], [
        Row.new([], [
          Tooltip.new([text: "Botão secundário", show_delay: 2000], [Button.new(label: "Delay 2s")]),
          Tooltip.new([text: "Este é um tooltip mais longo para demonstrar texto extenso"], [Button.new(label: "Texto Longo")])
        ])
      ]),

      Card.new([title: "Tooltip Desabilitado"], [
        Tooltip.new([text: "Não deve aparecer", disabled: true], [Button.new(label: "Sem Tooltip")])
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
