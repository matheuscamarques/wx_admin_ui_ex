defmodule WxAdminUiEx.Views.CheckboxDemo do
  @moduledoc """
  Demonstração das variações do componente Checkbox (estados, alinhamentos, desabilitado e estado indeterminado).
  """
  use GenServer
  import Bitwise

  alias WxMaterial.Components.{
    Card,
    Text,
    Row,
    Checkbox,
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

    state = %{
      widget: panel,
      wx_env: wx_env,
      # Estado das subtarefas (Parent-Child demo)
      child1: false,
      child2: false,
      child3: false,
      # Referências das caixas de marcação físicas
      parent_ref: nil,
      child1_ref: nil,
      child2_ref: nil,
      child3_ref: nil
    }

    # Renderiza a UI e retorna
    vdom = render_vdom(state)
    root_widget = WxMaterial.UI.mount(vdom, parent: panel, wx_env: wx_env)

    main_sizer = :wxBoxSizer.new(8) # wxVERTICAL
    :wxSizer.add(main_sizer, root_widget, proportion: 1, flag: 8192 ||| 240, border: 20)

    :wxWindow.setSizer(panel, main_sizer)
    :wxWindow.layout(panel)

    {:ok, state}
  end

  # Montagem funcional do VDOM da tela
  defp render_vdom(state) do
    ScrolledWindow.new([proportion: 1], [
      Text.new(content: "Demonstração do Componente Checkbox", variant: :headline),
      Text.new(content: "Checkbox estilizado e acessível para controle de valores booleanos e estados indeterminados.", variant: :caption),

      # 1. Checkboxes Básicos
      Card.new([], [
        Text.new(content: "1. Checkboxes Básicos e Alinhamento", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "Demonstração de caixas padrão e caixas com o rótulo posicionado antes ou depois.", variant: :caption),

        Row.new([], [
          Checkbox.new(label: "Check me!", checked: true),
          Checkbox.new(label: "Rótulo Antes (Before)", label_position: :before),
          Checkbox.new(label: "Desabilitado (Checked)", checked: true, disabled: true),
          Checkbox.new(label: "Desabilitado (Unchecked)", checked: false, disabled: true)
        ])
      ]),

      # 2. Parent-Child Task (Estado Indeterminado)
      Card.new([], [
        Text.new(content: "2. Estado Indeterminado (Parent-Child Task)", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "O checkbox pai entra no estado indeterminado quando apenas algumas sub-tarefas estão marcadas.", variant: :caption),

        Checkbox.new(
          label: "Tarefa Pai (Parent Task)",
          three_state: true,
          indeterminate: true, # inicia como indeterminado pois as filhas estão desmarcadas
          on_change: fn checked -> send(__MODULE__, {:parent_toggled, checked}) end,
          ref: fn ref -> send(__MODULE__, {:save_ref, :parent_ref, ref}) end
        ),

        # Margem de recuo para simbolizar a relação de dependência
        Row.new([], [
          Checkbox.new(
            label: "  ↳ Sub-tarefa 1",
            checked: state.child1,
            on_change: fn checked -> send(__MODULE__, {:child_toggled, 1, checked}) end,
            ref: fn ref -> send(__MODULE__, {:save_ref, :child1_ref, ref}) end
          ),
          Checkbox.new(
            label: "  ↳ Sub-tarefa 2",
            checked: state.child2,
            on_change: fn checked -> send(__MODULE__, {:child_toggled, 2, checked}) end,
            ref: fn ref -> send(__MODULE__, {:save_ref, :child2_ref, ref}) end
          ),
          Checkbox.new(
            label: "  ↳ Sub-tarefa 3",
            checked: state.child3,
            on_change: fn checked -> send(__MODULE__, {:child_toggled, 3, checked}) end,
            ref: fn ref -> send(__MODULE__, {:save_ref, :child3_ref, ref}) end
          )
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
  def handle_info({:child_toggled, idx, checked}, state) do
    # Atualiza o estado da sub-tarefa correspondente
    state = Map.put(state, :"child#{idx}", checked)

    # Recalcula estados do pai
    c1 = state.child1
    c2 = state.child2
    c3 = state.child3

    all_checked = c1 && c2 && c3
    all_unchecked = not c1 && not c2 && not c3

    if state.parent_ref && not :wx.is_null(state.parent_ref) do
      cond do
        all_checked ->
          :wxCheckBox.set3StateValue(state.parent_ref, 1)

        all_unchecked ->
          :wxCheckBox.set3StateValue(state.parent_ref, 0)

        true ->
          :wxCheckBox.set3StateValue(state.parent_ref, 2)
      end
    end

    {:noreply, state}
  end

  @impl true
  def handle_info({:parent_toggled, checked}, state) do
    # Atualiza todos os filhos físicos
    if state.child1_ref && not :wx.is_null(state.child1_ref) do
      :wxCheckBox.setValue(state.child1_ref, checked)
    end
    if state.child2_ref && not :wx.is_null(state.child2_ref) do
      :wxCheckBox.setValue(state.child2_ref, checked)
    end
    if state.child3_ref && not :wx.is_null(state.child3_ref) do
      :wxCheckBox.setValue(state.child3_ref, checked)
    end

    # Atualiza o estado local do GenServer
    state = %{state | child1: checked, child2: checked, child3: checked}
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
