defmodule WxAdminUiEx.Views.TabsDemo do
  use GenServer
  import Bitwise

  alias WxMaterial.Components.{
    Card,
    Text,
    Notebook,
    Button,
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
      Text.new(content: "Demonstração do Componente Tabs (Notebook)", variant: :headline),
      Text.new(content: "Abas estilo Material Design. Similar ao <mat-tab-group>.", variant: :caption),

      Card.new([title: "Abas Simples"], [
        Notebook.new([], [
          Text.new(tab_title: "Informações", content: "Conteúdo da aba de informações.", variant: :body),
          Text.new(tab_title: "Configurações", content: "Aqui você ajusta as configurações do sistema.", variant: :body),
          Text.new(tab_title: "Ajuda", content: "Precisa de ajuda? Consulte a documentação.", variant: :body)
        ])
      ]),

      Card.new([title: "Abas com Conteúdo Rico"], [
        Notebook.new([], [
          Row.new([tab_title: "Perfil"], [
            Text.new(content: "Nome: João Silva", variant: :body),
            Text.new(content: "Email: joao@exemplo.com", variant: :body)
          ]),
          Row.new([tab_title: "Notificações"], [
            Button.new(label: "Ativar Notificações"),
            Button.new(label: "Desativar Notificações")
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
