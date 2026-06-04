defmodule WxAdminUiEx.Views.TableDemo do
  use GenServer
  import Bitwise

  alias WxMaterial.Components.{
    Card,
    Text,
    Table,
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
    columns = [
      [label: "ID", key: :id, width: 50],
      [label: "Nome", key: :nome, width: 150],
      [label: "Email", key: :email, width: 200],
      [label: "Cargo", key: :cargo, width: 120],
      [label: "Ativo", key: :ativo, width: 80]
    ]

    data = [
      %{id: 1, nome: "João Silva", email: "joao@exemplo.com", cargo: "Desenvolvedor", ativo: "Sim"},
      %{id: 2, nome: "Maria Souza", email: "maria@exemplo.com", cargo: "Designer", ativo: "Sim"},
      %{id: 3, nome: "Carlos Lima", email: "carlos@exemplo.com", cargo: "Gerente", ativo: "Não"},
      %{id: 4, nome: "Ana Costa", email: "ana@exemplo.com", cargo: "Analista", ativo: "Sim"},
      %{id: 5, nome: "Pedro Rocha", email: "pedro@exemplo.com", cargo: "DevOps", ativo: "Sim"},
      %{id: 6, nome: "Lúcia Alves", email: "lucia@exemplo.com", cargo: "QA", ativo: "Sim"},
      %{id: 7, nome: "Fábio Santos", email: "fabio@exemplo.com", cargo: "Tech Lead", ativo: "Sim"},
      %{id: 8, nome: "Camila Dias", email: "camila@exemplo.com", cargo: "Estagiária", ativo: "Não"}
    ]

    ScrolledWindow.new([proportion: 1], [
      Text.new(content: "Demonstração do Componente Table", variant: :headline),
      Text.new(content: "Tabela de dados estilo Material Design. Similar ao <mat-table>.", variant: :caption),

      Card.new([title: "Tabela de Usuários"], [
        Table.new(columns: columns, data: data)
      ]),

      Card.new([title: "Tabela Vazia"], [
        Text.new(content: "Tabela exibida sem dados.", variant: :body),
        Table.new(columns: [[label: "Coluna A", key: :a, width: 150]], data: [])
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
