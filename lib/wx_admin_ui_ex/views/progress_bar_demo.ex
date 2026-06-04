defmodule WxAdminUiEx.Views.ProgressBarDemo do
  @moduledoc """
  Demonstração do componente ProgressBar (mat-progress-bar) em modos determinate, indeterminate, buffer e query.
  Contém uma barra determinate atualizada por um timer concorrente.
  """
  use GenServer
  import Bitwise

  alias WxMaterial.Components.{
    Card,
    Text,
    ProgressBar,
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

    # Inicia um timer para atualizar o progresso determinate periodicamente
    {:ok, timer_ref} = :timer.send_interval(300, self(), :tick_progress)

    state = %{
      widget: panel,
      sizer: sizer,
      wx_env: wx_env,
      progress_value: 0,
      timer_ref: timer_ref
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
      Text.new(content: "Demonstração do Componente Progress Bar", variant: :headline),
      Text.new(content: "As barras de progresso horizontais indicam atividade, carregamento ou o status de uma operação em andamento.", variant: :caption),

      # 1. Determinate ProgressBar
      Card.new([], [
        Text.new(content: "1. Modo Determinado (determinate)", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "Usado quando o percentual de conclusão da operação é conhecido. Atualizado dinamicamente por um timer:", variant: :caption),
        Text.new(content: "Progresso atual: #{state.progress_value}%", variant: :caption),

        ProgressBar.new([
          mode: :determinate,
          value: state.progress_value,
          range: 100
        ])
      ]),

      # 2. Indeterminate ProgressBar
      Card.new([], [
        Text.new(content: "2. Modo Indeterminado (indeterminate)", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "Usado quando a operação está em andamento, mas o tempo total ou percentual é desconhecido. Animação fluida e concorrente auto-gerenciada:", variant: :caption),

        ProgressBar.new([
          mode: :indeterminate
        ])
      ]),

      # 3. Query ProgressBar
      Card.new([], [
        Text.new(content: "3. Modo Consulta (query)", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "Usado para pré-carregamento antes que o progresso real comece. Renderiza como uma animação invertida:", variant: :caption),

        ProgressBar.new([
          mode: :query
        ])
      ])
    ])
  end

  @impl true
  def handle_call(:get_widget, _from, state) do
    {:reply, state.widget, state}
  end

  # Incrementa o progresso periodicamente e atualiza a tela
  @impl true
  def handle_info(:tick_progress, state) do
    next_val = state.progress_value + 5
    next_val = if next_val > 100, do: 0, else: next_val
    state = %{state | progress_value: next_val}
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

  # Limpa o timer ao fechar a tela para evitar vazamentos
  @impl true
  def terminate(_reason, state) do
    if state.timer_ref do
      :timer.cancel(state.timer_ref)
    end
    :ok
  end
end
