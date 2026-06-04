defmodule WxAdminUiEx.Views.PaginatorDemo do
  @moduledoc """
  Demonstração do componente Paginator (mat-paginator) integrado a uma lista paginada de dados reais fictícios.
  """
  use GenServer
  import Bitwise

  alias WxMaterial.Components.{
    Card,
    Text,
    List,
    ListItem,
    ListItemTitle,
    ListItemLine,
    Paginator,
    ScrolledWindow
  }

  @mock_users [
    %{name: "Filipe Silva", role: "Engenheiro de Software"},
    %{name: "Gabriela Souza", role: "UX Designer"},
    %{name: "Ana Oliveira", role: "Gerente de Produto"},
    %{name: "Bruno Costa", role: "Tech Lead"},
    %{name: "Carlos Santos", role: "Analista QA"},
    %{name: "Diana Lima", role: "DevOps Engineer"},
    %{name: "Eduardo Ribeiro", role: "Frontend Dev"},
    %{name: "Fernanda Alves", role: "Backend Dev"},
    %{name: "Gustavo Nogueira", role: "Data Scientist"},
    %{name: "Helena Ramos", role: "Product Designer"},
    %{name: "Igor Martins", role: "Security Analyst"},
    %{name: "Julia Ferraz", role: "HR Specialist"},
    %{name: "Kleber Pinto", role: "Database Admin"},
    %{name: "Larissa Melo", role: "Content Writer"},
    %{name: "Mauricio Rocha", role: "Sales Executive"},
    %{name: "Natalia Cruz", role: "Marketing Manager"},
    %{name: "Otavio Faria", role: "Solutions Architect"},
    %{name: "Patricia Gomes", role: "Scrum Master"},
    %{name: "Quirino Neto", role: "Support Engineer"},
    %{name: "Renata Abreu", role: "Financial Analyst"},
    %{name: "Samuel Dias", role: "Mobile Developer"},
    %{name: "Tatiana Vieira", role: "Cloud Specialist"},
    %{name: "Ulysses Cabral", role: "Data Engineer"},
    %{name: "Valeria Correa", role: "QA Engineer"},
    %{name: "Wagner Moura", role: "Art Director"}
  ]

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
      page_index: 0,
      page_size: 5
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
    # Calcula os itens visíveis para a página atual
    start_offset = state.page_index * state.page_size
    visible_users = Enum.slice(@mock_users, start_offset, state.page_size)

    ScrolledWindow.new([proportion: 1], [
      Text.new(content: "Demonstração do Componente Paginator", variant: :headline),
      Text.new(content: "O paginator fornece navegação para dados paginados, exibindo controles de tamanho de página e setas de avanço/recuo.", variant: :caption),

      Card.new([], [
        Text.new(content: "Lista de Colaboradores Paginada", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "Visualização interativa baseada no estado interno do paginador.", variant: :caption),

        # Tabela / Lista Paginada
        List.new([],
          Enum.map(visible_users, fn user ->
            ListItem.new([], [
              ListItemTitle.new(content: user.name),
              ListItemLine.new(content: user.role)
            ])
          end)
        ),

        # Paginador
        Paginator.new([
          length: length(@mock_users),
          page_size: state.page_size,
          page_index: state.page_index,
          page_size_options: [5, 10, 15, 25],
          on_page_change: fn params -> send(__MODULE__, {:page_change, params}) end
        ])
      ])
    ])
  end

  @impl true
  def handle_call(:get_widget, _from, state) do
    {:reply, state.widget, state}
  end

  @impl true
  def handle_info({:page_change, params}, state) do
    state = Map.merge(state, params)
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
