defmodule WxAdminUiEx.Views.DatePickerDemo do
  @moduledoc """
  Demonstração das variações do componente DatePicker e DateRangePicker (Básico, Intervalo, Validação e Desabilitado).
  """
  use GenServer
  import Bitwise

  alias WxMaterial.Components.{
    Card,
    Text,
    Row,
    DatePicker,
    DateRangePicker,
    ScrolledWindow,
    FieldWrapper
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
      wx_env: wx_env,
      selected_date: ~D[2026-06-04],
      range_start: ~D[2026-06-15],
      range_end: ~D[2026-06-20],
      # refs para atualizar textos de rótulo dinamicamente
      date_label_ref: nil,
      range_label_ref: nil
    }

    # Renderiza a UI inicial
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
      Text.new(content: "Demonstração do Componente Datepicker", variant: :headline),
      Text.new(content: "O datepicker permite aos usuários inserir uma data por digitação ou escolhendo no calendário flutuante.", variant: :caption),

      # 1. Basic Datepicker
      Card.new([], [
        Text.new(content: "1. Datepicker Básico e Vinculação de Valor", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "Selecione uma data para ver a atualização do valor em tempo real.", variant: :caption),

        Row.new([], [
          FieldWrapper.new([label: "Escolha uma data"], [
            DatePicker.new(
              value: state.selected_date,
              on_change: fn date -> send(self(), {:date_selected, date}) end
            )
          ])
        ]),
        Text.new(
          content: "Data selecionada: #{Date.to_string(state.selected_date)}",
          variant: :body,
          foreground_colour: {92, 6, 28},
          ref: fn ref -> send(self(), {:save_ref, :date_label_ref, ref}) end
        )
      ]),

      # 2. Date Range Picker
      Card.new([], [
        Text.new(content: "2. Seleção de Intervalo de Datas (Date Range)", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "Permite aos usuários selecionar datas de início e término em conjunto.", variant: :caption),

        Row.new([], [
          FieldWrapper.new([label: "Selecione o intervalo"], [
            DateRangePicker.new(
              start_value: state.range_start,
              end_value: state.range_end,
              on_change: fn range -> send(self(), {:range_selected, range}) end
            )
          ])
        ]),
        Text.new(
          content: "Intervalo selecionado: #{Date.to_string(state.range_start)} até #{Date.to_string(state.range_end)}",
          variant: :body,
          foreground_colour: {92, 6, 28},
          ref: fn ref -> send(self(), {:save_ref, :range_label_ref, ref}) end
        )
      ]),

      # 3. Validation
      Card.new([], [
        Text.new(content: "3. Validação de Intervalo Máximo e Mínimo", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "As datas fora do intervalo de Junho de 2026 (01/06/2026 a 30/06/2026) estão desabilitadas no calendário.", variant: :caption),

        Row.new([], [
          FieldWrapper.new([label: "Escolha em Junho/2026"], [
            DatePicker.new(
              value: ~D[2026-06-15],
              min: ~D[2026-06-01],
              max: ~D[2026-06-30]
            )
          ])
        ])
      ]),

      # 4. Disabled
      Card.new([], [
        Text.new(content: "4. Estado Desabilitado", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "Inibe a interação do usuário mantendo o layout e as cores do Material Design.", variant: :caption),

        Row.new([], [
          FieldWrapper.new([label: "Seletor bloqueado"], [
            DatePicker.new(
              value: ~D[2026-06-04],
              disabled: true
            )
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
  def handle_info({:save_ref, key, ref}, state) do
    {:noreply, Map.put(state, key, ref)}
  end

  @impl true
  def handle_info({:date_selected, date}, state) do
    state = %{state | selected_date: date || state.selected_date}

    # Atualiza o texto do rótulo de data fisicamente
    if state.date_label_ref && not :wx.is_null(state.date_label_ref) do
      :wxStaticText.setLabel(state.date_label_ref, String.to_charlist("Data selecionada: #{Date.to_string(state.selected_date)}"))
    end

    {:noreply, state}
  end

  @impl true
  def handle_info({:range_selected, %{start: s, end: e}}, state) do
    state = %{state | range_start: s || state.range_start, range_end: e || state.range_end}

    # Atualiza o texto do intervalo fisicamente
    if state.range_label_ref && not :wx.is_null(state.range_label_ref) do
      label_txt = "Intervalo selecionado: #{Date.to_string(state.range_start)} até #{Date.to_string(state.range_end)}"
      :wxStaticText.setLabel(state.range_label_ref, String.to_charlist(label_txt))
    end

    {:noreply, state}
  end

  # Direciona cliques, focos, inputs e hooks do C++
  @impl true
  def handle_info({:wx, _, _, _, _} = raw_event, state) do
    WxMaterial.UI.dispatch_event(raw_event)
    {:noreply, state}
  end

  def handle_info(_msg, state) do
    {:noreply, state}
  end
end
