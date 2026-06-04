defmodule WxAdminUiEx.Views.ProgressSpinnerDemo do
  use GenServer
  import Bitwise

  alias WxMaterial.Components.{
    Card,
    Text,
    Row,
    ProgressSpinner,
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

    sizer = :wxBoxSizer.new(8)
    :wxWindow.setSizer(panel, sizer)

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
      Text.new(content: "Demonstração do Componente Progress Spinner", variant: :headline),
      Text.new(content: "Os spinners circulares indicam progresso ou atividade. O <mat-spinner> é um alias para <mat-progress-spinner mode=\"indeterminate\">.", variant: :caption),

      Card.new([], [
        Text.new(content: "1. Modo Determinado (determinate)", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "Usado quando o percentual de conclusão é conhecido. O valor é preenchido de 0% a 100%. Atualizado dinamicamente por timer:", variant: :caption),
        Text.new(content: "Progresso atual: #{state.progress_value}%", variant: :caption),

        Row.new([], [
          ProgressSpinner.new([
            mode: :determinate,
            value: state.progress_value,
            diameter: 64,
            stroke_width: 5,
            color: {92, 6, 28}
          ]),
          ProgressSpinner.new([
            mode: :determinate,
            value: state.progress_value,
            diameter: 48,
            stroke_width: 4,
            color: {33, 150, 243}
          ]),
          ProgressSpinner.new([
            mode: :determinate,
            value: state.progress_value,
            diameter: 36,
            stroke_width: 3,
            color: {76, 175, 80}
          ])
        ])
      ]),

      Card.new([], [
        Text.new(content: "2. Modo Indeterminado (indeterminate) / <mat-spinner>", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "Usado quando a operação está em andamento, mas o tempo total é desconhecido. O arco gira continuamente:", variant: :caption),

        Row.new([], [
          ProgressSpinner.new([
            mode: :indeterminate,
            diameter: 64,
            stroke_width: 5,
            color: {92, 6, 28}
          ]),
          ProgressSpinner.new([
            mode: :indeterminate,
            diameter: 48,
            stroke_width: 4,
            color: {33, 150, 243}
          ]),
          ProgressSpinner.new([
            mode: :indeterminate,
            diameter: 36,
            stroke_width: 3,
            color: {76, 175, 80}
          ])
        ])
      ]),

      Card.new([], [
        Text.new(content: "3. Personalização de Tamanho e Cor", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "Os spinners aceitam propriedades de :diameter, :stroke_width, :color e :track_color para customização visual:", variant: :caption),

        Row.new([], [
          ProgressSpinner.new([
            mode: :indeterminate,
            diameter: 80,
            stroke_width: 8,
            color: {255, 87, 34},
            track_color: {255, 224, 178}
          ]),
          ProgressSpinner.new([
            mode: :determinate,
            value: 65,
            diameter: 80,
            stroke_width: 8,
            color: {156, 39, 176},
            track_color: {243, 229, 245}
          ]),
          ProgressSpinner.new([
            mode: :indeterminate,
            diameter: 56,
            stroke_width: 6,
            color: {0, 150, 136},
            track_color: {178, 223, 219}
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

  @impl true
  def terminate(_reason, state) do
    if state.timer_ref do
      :timer.cancel(state.timer_ref)
    end
    :ok
  end
end
