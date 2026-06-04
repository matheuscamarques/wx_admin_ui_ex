defmodule WxAdminUiEx.Views.ExpansionPanelDemo do
  @moduledoc """
  Demonstração dos componentes Accordion, ExpansionPanel, ExpansionPanelHeader, PanelTitle, PanelDescription e ActionRow.
  """
  use GenServer
  import Bitwise

  alias WxMaterial.Components.{
    Card,
    Text,
    Button,
    Accordion,
    ExpansionPanel,
    ExpansionPanelHeader,
    PanelTitle,
    PanelDescription,
    ActionRow,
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
      Text.new(content: "Demonstração do Componente Expansion Panel", variant: :headline),
      Text.new(content: "Expansion panels fornecem uma visualização de detalhes-resumo recolhível e expansível.", variant: :caption),

      # 1. Painel de Expansão Básico
      Card.new([], [
        Text.new(content: "1. Painel de Expansão Básico", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "Um painel de expansão simples e isolado.", variant: :caption),
        
        ExpansionPanel.new([expanded: false], [
          ExpansionPanelHeader.new([], [
            PanelTitle.new(content: "Título da Expansão"),
            PanelDescription.new(content: "Clique para expandir/recolher")
          ]),
          Text.new(content: "Este é o conteúdo principal do painel de expansão. Ele pode conter qualquer componente visual, como textos, formulários e imagens.", variant: :body)
        ])
      ]),

      # 2. Acordeão de Seleção Única
      Card.new([], [
        Text.new(content: "2. Acordeão de Seleção Única (multi: false)", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "Apenas um painel pode ser expandido por vez. Ao abrir um, os outros se fecham automaticamente.", variant: :caption),

        Accordion.new([multi: false], [
          ExpansionPanel.new([expanded: true], [
            ExpansionPanelHeader.new([], [
              PanelTitle.new(content: "Painel Autoconsciente 1"),
              PanelDescription.new(content: "Eu iniciei aberto")
            ]),
            Text.new(content: "Conteúdo do primeiro painel. Quando você abrir o Painel 2, este painel se fechará automaticamente.", variant: :body)
          ]),
          ExpansionPanel.new([], [
            ExpansionPanelHeader.new([], [
              PanelTitle.new(content: "Painel Autoconsciente 2"),
              PanelDescription.new(content: "Eu iniciei fechado")
            ]),
            Text.new(content: "Conteúdo do segundo painel. Ele agora está visível!", variant: :body)
          ])
        ])
      ]),

      # 3. Linha de Ações (Action Row)
      Card.new([], [
        Text.new(content: "3. Linha de Ações (Action Row)", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "Ações do usuário podem ser incluídas na parte inferior do painel, visíveis apenas quando expandido.", variant: :caption),

        ExpansionPanel.new([], [
          ExpansionPanelHeader.new([], [
            PanelTitle.new(content: "Configurações de Conta"),
            PanelDescription.new(content: "Gerencie dados pessoais")
          ]),
          Text.new(content: "Para alterar sua senha ou informações de contato, preencha os dados do formulário e clique em salvar.", variant: :body),
          ActionRow.new([], [
            Button.new(label: "Cancelar", appearance: :text, on_click: fn -> IO.puts("Clicou em cancelar") end),
            Button.new(label: "Salvar", appearance: :filled, on_click: fn -> IO.puts("Clicou em salvar") end)
          ])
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
