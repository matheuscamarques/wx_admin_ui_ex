defmodule WxMaterial.Components.ButtonToggleGroup do
  @moduledoc """
  Contêiner para agrupar botões de alternância (ButtonToggles).
  Funciona no modo exclusivo (seleção única estilo rádio) ou múltiplo (estilo checkbox).
  """
  alias WxMaterial.Node
  import Bitwise

  @wxEXPAND 8192
  @wxALL 240

  # API Pura
  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  # API de Atualização Externa
  def set_selected_values(group_panel, values) do
    group_state = Process.get({group_panel, :group_state})
    if group_state do
      target_list = List.wrap(values)
      new_toggles =
        Enum.map(group_state.toggles, fn toggle ->
          should_select = toggle.value in target_list
          WxMaterial.Components.ButtonToggle.update_toggle_style(toggle.widget, should_select)
          %{toggle | selected: should_select}
        end)

      new_group_state = %{group_state | toggles: new_toggles}
      Process.put({group_panel, :group_state}, new_group_state)

      update_form_value(new_group_state)
    end
  end

  # Função de renderização (impura, chama :wx)
  def render(parent, props, mount_children_fn) do
    vertical = Map.get(props, :vertical, false)
    form_pid = Map.get(props, :form_pid)
    field_name = Map.get(props, :field_name)

    group_panel = :wxPanel.new(parent)
    :wxWindow.setBackgroundColour(group_panel, :wxWindow.getBackgroundColour(parent))

    sizer_dir = if vertical, do: 8, else: 4 # wxVERTICAL = 8, wxHORIZONTAL = 4
    sizer = :wxBoxSizer.new(sizer_dir)
    :wxWindow.setSizer(group_panel, sizer)

    # Inicializa estado do grupo no dicionário de processo
    group_state = %{
      panel: group_panel,
      multiple: Map.get(props, :multiple, false),
      form_pid: form_pid,
      field_name: field_name,
      toggles: []
    }
    Process.put({group_panel, :group_state}, group_state)

    if form_pid && field_name do
      WxMaterial.Components.FormContext.register_field(form_pid, field_name, {self(), group_panel})
    end

    # Monta os botões filhos
    children_widgets = mount_children_fn.(group_panel)

    Enum.each(children_widgets, fn {child_widget, _child_props} ->
      :wxSizer.add(sizer, child_widget, proportion: 0, flag: @wxEXPAND ||| @wxALL, border: 2)
    end)

    # Eventos de Erro
    WxMaterial.UI.register_event(group_panel, :set_error, fn _msg -> :ok end)
    WxMaterial.UI.register_event(group_panel, :clear_error, fn -> :ok end)

    :wxWindow.layout(group_panel)
    group_panel
  end

  # Envia seleção para o formulário
  def update_form_value(group_state) do
    selected_value_or_values =
      if group_state.multiple do
        group_state.toggles
        |> Enum.filter(& &1.selected)
        |> Enum.map(& &1.value)
      else
        case Enum.find(group_state.toggles, & &1.selected) do
          nil -> nil
          toggle -> toggle.value
        end
      end

    if group_state.form_pid && group_state.field_name do
      WxMaterial.Components.FormContext.update_field(
        group_state.form_pid,
        group_state.field_name,
        selected_value_or_values
      )
    end
  end
end

defmodule WxMaterial.Components.ButtonToggle do
  @moduledoc """
  Botão individual de alternância para uso interno do ButtonToggleGroup.
  """
  alias WxMaterial.Node

  # API Pura
  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  # Função de renderização (impura, chama :wx)
  def render(parent, props, _mount_children_fn) do
    value = Map.get(props, :value)
    label = Map.get(props, :label, "")
    selected = Map.get(props, :selected, false)

    # O parent é o group_panel
    btn = :wxButton.new(parent, -1, label: String.to_charlist(label))

    :wxButton.connect(btn, :command_button_clicked)
    :wxButton.connect(btn, :enter_window)
    :wxButton.connect(btn, :leave_window)

    register_toggle_with_group(parent, btn, value, selected)
    update_toggle_style(btn, selected)

    # Tratamento de cliques
    WxMaterial.UI.register_event(btn, "click", fn ->
      handle_toggle_click(parent, btn)
    end)

    btn
  end

  # Registra o botão no grupo contêiner
  defp register_toggle_with_group(group_panel, btn, value, selected) do
    group_state = Process.get({group_panel, :group_state})
    if group_state do
      toggle_info = %{widget: btn, value: value, selected: selected}
      new_toggles = group_state.toggles ++ [toggle_info]
      new_group_state = %{group_state | toggles: new_toggles}
      Process.put({group_panel, :group_state}, new_group_state)

      if not group_state.multiple and selected do
        # Desmarca os outros já registrados se for seleção exclusiva
        enforce_exclusive_selection(group_panel, btn)
      else
        WxMaterial.Components.ButtonToggleGroup.update_form_value(new_group_state)
      end
    end
  end

  defp enforce_exclusive_selection(group_panel, active_btn) do
    group_state = Process.get({group_panel, :group_state})
    if group_state do
      new_toggles =
        Enum.map(group_state.toggles, fn toggle ->
          should_select = toggle.widget == active_btn
          update_toggle_style(toggle.widget, should_select)
          %{toggle | selected: should_select}
        end)

      new_group_state = %{group_state | toggles: new_toggles}
      Process.put({group_panel, :group_state}, new_group_state)
      WxMaterial.Components.ButtonToggleGroup.update_form_value(new_group_state)
    end
  end

  # Processa clique e alterna estado
  def handle_toggle_click(group_panel, clicked_btn) do
    group_state = Process.get({group_panel, :group_state})
    if group_state do
      new_toggles =
        Enum.map(group_state.toggles, fn toggle ->
          if toggle.widget == clicked_btn do
            new_sel = if group_state.multiple, do: !toggle.selected, else: true
            update_toggle_style(toggle.widget, new_sel)
            %{toggle | selected: new_sel}
          else
            if not group_state.multiple do
              update_toggle_style(toggle.widget, false)
              %{toggle | selected: false}
            else
              toggle
            end
          end
        end)

      new_group_state = %{group_state | toggles: new_toggles}
      Process.put({group_panel, :group_state}, new_group_state)
      WxMaterial.Components.ButtonToggleGroup.update_form_value(new_group_state)
    end
  end

  # Eventos de Hover
  def handle_event("mouse_enter", btn, _props) do
    group_panel = :wxWindow.getParent(btn)
    group_state = Process.get({group_panel, :group_state})
    if group_state do
      toggle = Enum.find(group_state.toggles, & &1.widget == btn)
      if toggle do
        hover_bg = if toggle.selected, do: {120, 10, 40}, else: {225, 225, 225}
        :wxButton.setBackgroundColour(btn, hover_bg)
        :wxWindow.refresh(btn)
      end
    end
  end

  def handle_event("mouse_leave", btn, _props) do
    group_panel = :wxWindow.getParent(btn)
    group_state = Process.get({group_panel, :group_state})
    if group_state do
      toggle = Enum.find(group_state.toggles, & &1.widget == btn)
      if toggle do
        bg = if toggle.selected, do: {92, 6, 28}, else: {240, 240, 240}
        :wxButton.setBackgroundColour(btn, bg)
        :wxWindow.refresh(btn)
      end
    end
  end

  def handle_event(_event, _btn, _props), do: :ok

  # Helper para atualizar a cor do botão baseado no estado de seleção
  def update_toggle_style(btn, selected) do
    {bg, fg} =
      if selected do
        {{92, 6, 28}, {255, 255, 255}} # preenchido burgundy
      else
        {{240, 240, 240}, {92, 6, 28}} # cinza claro, texto burgundy
      end

    :wxButton.setBackgroundColour(btn, bg)
    :wxButton.setForegroundColour(btn, fg)

    font = :wxFont.new(10, 74, 90, 92) # SWISS bold
    :wxButton.setFont(btn, font)
    :wxFont.destroy(font)

    :wxWindow.refresh(btn)
  end
end
