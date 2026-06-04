defmodule WxAdminUiEx.Views.SnackBarDemo do
  use GenServer
  import Bitwise

  alias WxMaterial.Components.{
    Card,
    Text,
    Button,
    Row,
    ScrolledWindow
  }

  alias WxMaterial.Components.SnackBar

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
      parent: parent
    }

    vdom = render_vdom(state)
    root_widget = WxMaterial.UI.mount(vdom, parent: panel, wx_env: wx_env)

    main_sizer = :wxBoxSizer.new(8)
    :wxSizer.add(main_sizer, root_widget, proportion: 1, flag: 8192 ||| 240, border: 20)

    :wxWindow.setSizer(panel, main_sizer)
    :wxWindow.layout(panel)

    {:ok, state}
  end

  defp render_vdom(_state) do
    ScrolledWindow.new([proportion: 1], [
      Text.new(content: "Demonstração do Componente SnackBar", variant: :headline),
      Text.new(content: "Notificações temporárias estilo Material Design. Similar ao MatSnackBar do Angular Material.", variant: :caption),

      Card.new([], [
        Text.new(content: "1. SnackBar Simples", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "Exibe uma mensagem temporária na parte inferior da tela:", variant: :caption),

        Button.new(
          label: "Mostrar SnackBar Simples",
          on_click: fn -> send(__MODULE__, :show_simple) end
        )
      ]),

      Card.new([], [
        Text.new(content: "2. SnackBar com Ação", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "Exibe uma mensagem com botão de ação:", variant: :caption),

        Button.new(
          label: "Mostrar SnackBar com Ação",
          on_click: fn -> send(__MODULE__, :show_action) end
        )
      ]),

      Card.new([], [
        Text.new(content: "3. SnackBar com Duração Personalizada", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "SnackBars podem ter duração configurável (5 segundos):", variant: :caption),

        Row.new([], [
          Button.new(
            label: "5s - Sem ação",
            on_click: fn -> send(__MODULE__, :show_long) end
          ),
          Button.new(
            label: "1s - Rápida",
            on_click: fn -> send(__MODULE__, :show_short) end
          )
        ])
      ]),

      Card.new([], [
        Text.new(content: "4. SnackBar Colorida", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "SnackBars com cores personalizadas para diferentes tipos de mensagem:", variant: :caption),

        Row.new([], [
          Button.new(
            label: "Sucesso (Verde)",
            on_click: fn -> send(__MODULE__, :show_success) end
          ),
          Button.new(
            label: "Erro (Vermelho)",
            on_click: fn -> send(__MODULE__, :show_error) end
          ),
          Button.new(
            label: "Info (Azul)",
            on_click: fn -> send(__MODULE__, :show_info) end
          )
        ])
      ])
    ])
  end

  defp find_frame(widget) do
    case :wxWindow.getParent(widget) do
      {:wx_ref, _, :wxFrame, _} = frame -> frame
      {:wx_ref, _, :wxPanel, _} = parent -> find_frame(parent)
      _ -> nil
    end
  end

  @impl true
  def handle_call(:get_widget, _from, state) do
    {:reply, state.widget, state}
  end

  @impl true
  def handle_info(:show_simple, state) do
    frame = find_frame(state.widget)
    if frame do
      SnackBar.show(frame, "Mensagem arquivada com sucesso!")
    end
    {:noreply, state}
  end

  @impl true
  def handle_info(:show_action, state) do
    frame = find_frame(state.widget)
    if frame do
      SnackBar.show(frame, "Item removido da lista", "Desfazer")
    end
    {:noreply, state}
  end

  @impl true
  def handle_info(:show_long, state) do
    frame = find_frame(state.widget)
    if frame do
      SnackBar.show(frame, "Esta mensagem ficará visível por 5 segundos", nil, duration: 5000)
    end
    {:noreply, state}
  end

  @impl true
  def handle_info(:show_short, state) do
    frame = find_frame(state.widget)
    if frame do
      SnackBar.show(frame, "Mensagem rápida!", nil, duration: 1000)
    end
    {:noreply, state}
  end

  @impl true
  def handle_info(:show_success, state) do
    frame = find_frame(state.widget)
    if frame do
      SnackBar.show(frame, "Operação realizada com sucesso!", nil,
        duration: 3000, color: {46, 125, 50}, text_color: {255, 255, 255})
    end
    {:noreply, state}
  end

  @impl true
  def handle_info(:show_error, state) do
    frame = find_frame(state.widget)
    if frame do
      SnackBar.show(frame, "Erro ao processar a solicitação", "Tentar novamente",
        duration: 4000, color: {183, 28, 28}, text_color: {255, 255, 255})
    end
    {:noreply, state}
  end

  @impl true
  def handle_info(:show_info, state) do
    frame = find_frame(state.widget)
    if frame do
      SnackBar.show(frame, "Atualização disponível. Clique para baixar.", "Baixar",
        duration: 5000, color: {21, 101, 192}, text_color: {255, 255, 255},
        action_color: {255, 235, 59})
    end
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
