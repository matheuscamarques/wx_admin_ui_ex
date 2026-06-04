defmodule WxAdminUiEx.Views.DialogDemo do
  @moduledoc """
  Demonstração do componente Dialog (modalidade, título, conteúdo scrollable, botões com dialog_close e compartilhamento de dados).
  """
  use GenServer
  import Bitwise

  alias WxMaterial.Components.{
    Card,
    Text,
    Row,
    Button,
    Input,
    ScrolledWindow,
    Dialog,
    DialogTitle,
    DialogContent,
    DialogActions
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

    # Inicializa o FormContext para gerenciar o campo de texto do nome
    {:ok, form_pid} = WxMaterial.Components.FormContext.start_link(schema: %{user_name: []})

    state = %{
      widget: panel,
      sizer: sizer,
      wx_env: wx_env,
      form_pid: form_pid,
      simple_result: nil,
      shared_result: nil,
      user_name: ""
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
    ScrolledWindow.new([proportion: 1], [
      Text.new(content: "Demonstração do Componente Dialog", variant: :headline),
      Text.new(content: "Caixas de diálogo modais para confirmar ações do usuário, coletar informações ou exibir avisos.", variant: :caption),

      # 1. Confirmação Simples
      Card.new([], [
        Text.new(content: "1. Confirmação Simples", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "Abre um diálogo padrão com título, conteúdo explicativo e botões de confirmação/cancelamento.", variant: :caption),
        
        Row.new([], [
          Button.new(
            label: "Excluir Todos os Elementos", 
            appearance: :filled, 
            on_click: fn -> send(__MODULE__, :open_simple) end
          )
        ]),

        if state.simple_result do
          Text.new(content: "Último Resultado: #{state.simple_result}", variant: :body)
        else
          Text.new(content: "Nenhuma ação realizada ainda.", variant: :caption)
        end
      ]),

      # 2. Diálogo com Compartilhamento de Dados
      Card.new([], [
        Text.new(content: "2. Compartilhando Dados com o Diálogo", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "O diálogo recebe o nome inserido abaixo e exibe uma saudação personalizada, retornando a opção de pizza escolhida.", variant: :caption),

        Input.new(
          placeholder: "Digite seu nome",
          form_pid: state.form_pid,
          field_name: :user_name
        ),

        Row.new([], [
          Button.new(
            label: "Escolher Pizza Favorita", 
            appearance: :outlined, 
            on_click: fn -> send(__MODULE__, :open_shared) end
          )
        ]),

        if state.shared_result do
          Text.new(content: "Pizza Selecionada: #{state.shared_result}", variant: :body, foreground_colour: {33, 150, 243})
        else
          Text.new(content: "Aguardando seleção.", variant: :caption)
        end
      ])
    ])
  end

  @impl true
  def handle_call(:get_widget, _from, state) do
    {:reply, state.widget, state}
  end

  @impl true
  def handle_info(:open_simple, state) do
    # VDOM do conteúdo do diálogo simples
    dialog_content =
      DialogContent.new([], [
        DialogTitle.new(content: "Excluir elementos?"),
        Text.new(content: "Esta ação apagará permanentemente todos os registros do painel. Deseja continuar?", variant: :body),
        DialogActions.new([align: :end], [
          Button.new(label: "Cancelar", appearance: :text, dialog_close: "Cancelado"),
          Button.new(label: "Excluir", appearance: :filled, dialog_close: "Confirmado")
        ])
      ])

    Dialog.open(state.widget, "Confirmação", dialog_content, width: 400, height: 200)
    {:noreply, state}
  end

  @impl true
  def handle_info(:open_shared, state) do
    # Busca o nome digitado no formulário
    form_state = WxMaterial.Components.FormContext.get_state(state.form_pid)
    user_name = Map.get(form_state.data, :user_name, "")
    user_name = if user_name == "" or is_nil(user_name), do: "Visitante", else: user_name

    # VDOM do diálogo com dados compartilhados
    dialog_content =
      DialogContent.new([], [
        DialogTitle.new(content: "Escolha rápida de Pizza"),
        Text.new(content: "Olá, #{user_name}! Qual o seu sabor de pizza favorito?", variant: :body),
        
        DialogActions.new([align: :center], [
          Button.new(label: "Margarita", appearance: :outlined, dialog_close: "Margarita"),
          Button.new(label: "Calabresa", appearance: :outlined, dialog_close: "Calabresa"),
          Button.new(label: "Quatro Queijos", appearance: :outlined, dialog_close: "Quatro Queijos")
        ])
      ])

    Dialog.open(state.widget, "Menu de Pizzas", dialog_content, width: 450, height: 220, data: user_name)
    {:noreply, state}
  end

  # Recebe a notificação de fechamento do diálogo
  @impl true
  def handle_info({:dialog_closed, result}, state) do
    state =
      case result do
        nil ->
          state
        "Cancelado" ->
          %{state | simple_result: "Cancelado"}
        "Confirmado" ->
          %{state | simple_result: "Confirmado"}
        pizza ->
          %{state | shared_result: pizza}
      end

    update_ui(state)
    {:noreply, state}
  end

  # Direciona cliques, focos, inputs e hooks do C++
  @impl true
  def handle_info({:wx, _, _, _, _} = raw_event, state) do
    WxMaterial.UI.dispatch_event(raw_event)
    {:noreply, state}
  end

  # Direciona validações e notificações do FormContext
  @impl true
  def handle_info({:field_notification, widget, message}, state) do
    WxMaterial.UI.dispatch_field_notification(widget, message)
    {:noreply, state}
  end

  def handle_info(_msg, state) do
    {:noreply, state}
  end
end
