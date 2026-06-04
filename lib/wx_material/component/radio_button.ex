defmodule WxMaterial.Components.RadioGroup do
  @moduledoc """
  Contêiner para agrupar RadioButtons.
  Gerencia seleção única estilo rádio, similar ao <mat-radio-group>.
  """
  alias WxMaterial.Node

  @wxALL 240
  @wxVERTICAL 8
  @wxHORIZONTAL 4

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  def render(parent, props, mount_children_fn) do
    value = Map.get(props, :value)
    orientation = Map.get(props, :orientation, :vertical)
    label_position = Map.get(props, :label_position, :after)
    form_pid = Map.get(props, :form_pid)
    field_name = Map.get(props, :field_name)
    disabled = Map.get(props, :disabled, false)

    group_panel = :wxPanel.new(parent)
    :wxWindow.setBackgroundColour(group_panel, {255, 255, 255})

    sizer_dir = if orientation == :horizontal, do: @wxHORIZONTAL, else: @wxVERTICAL
    sizer = :wxBoxSizer.new(sizer_dir)
    :wxWindow.setSizer(group_panel, sizer)

    state = %{
      panel: group_panel,
      value: value,
      label_position: label_position,
      disabled: disabled,
      form_pid: form_pid,
      field_name: field_name,
      options: []
    }
    Process.put({group_panel, :radio_group_state}, state)

    on_change = Map.get(props, :on_change)
    if on_change do
      Process.put({group_panel, :radio_on_change}, on_change)
    end

    if form_pid && field_name do
      WxMaterial.Components.FormContext.register_field(form_pid, field_name, {self(), group_panel})
    end

    WxMaterial.UI.register_event(group_panel, :set_error, {__MODULE__, :handle_set_error, []})
    WxMaterial.UI.register_event(group_panel, :clear_error, {__MODULE__, :handle_clear_error, []})

    children_widgets = mount_children_fn.(group_panel)

    Enum.each(children_widgets, fn {child_widget, _child_props} ->
      :wxSizer.add(sizer, child_widget, proportion: 0, flag: @wxALL, border: 2)
    end)

    :wxWindow.layout(group_panel)
    group_panel
  end

  def set_value(group_panel, new_value) do
    state = Process.get({group_panel, :radio_group_state})
    if state do
      option = Enum.find(state.options, &(&1.value == new_value))
      if option do
        :wxRadioButton.setValue(option.widget, true)
        state = %{state | value: new_value}
        Process.put({group_panel, :radio_group_state}, state)
        notify_change(state)
      end
    end
  end

  def handle_option_selected(group_panel, selected_widget) do
    state = Process.get({group_panel, :radio_group_state})

    if state do
      selected_option = Enum.find(state.options, &(&1.widget == selected_widget))

      if selected_option do
        state = %{state | value: selected_option.value}
        Process.put({group_panel, :radio_group_state}, state)
        notify_change(state)
      end
    end
  end

  defp notify_change(state) do
    on_change = Process.get({state.panel, :radio_on_change})

    if on_change && is_function(on_change, 1) do
      on_change.(state.value)
    end

    if state.form_pid && state.field_name do
      WxMaterial.Components.FormContext.update_field(
        state.form_pid,
        state.field_name,
        state.value
      )
    end
  end

  def handle_set_error(_panel, _msg), do: :ok
  def handle_clear_error(_panel), do: :ok
end

defmodule WxMaterial.Components.RadioButton do
  @moduledoc """
  Botão de rádio individual.
  Deve ser usado dentro de um RadioGroup para gerenciamento de seleção.
  Similar ao <mat-radio-button>.
  """
  alias WxMaterial.Node

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  def render(parent, props, _mount_children_fn) do
    value = Map.get(props, :value)
    label = Map.get(props, :label, "")
    disabled = Map.get(props, :disabled, false)

    group_state = Process.get({parent, :radio_group_state})

    first_in_group = group_state && Enum.empty?(group_state.options)
    style = if first_in_group, do: 32, else: 0

    radio = :wxRadioButton.new(parent, -1, String.to_charlist(label), style: style)

    :wxRadioButton.connect(radio, :command_radiobutton_selected)

    if disabled do
      :wxWindow.disable(radio)
    end

    is_selected = group_state && group_state.value == value
    if is_selected do
      :wxRadioButton.setValue(radio, true)
    end

    register_with_group(parent, radio, value, group_state)

    WxMaterial.UI.register_event(radio, "radiobutton_selected", fn ->
      handle_selected(parent, radio)
    end)

    radio
  end

  defp register_with_group(group_panel, radio, value, group_state) do
    if group_state do
      option = %{widget: radio, value: value}
      new_options = group_state.options ++ [option]
      new_state = %{group_state | options: new_options}
      Process.put({group_panel, :radio_group_state}, new_state)
    end
  end

  defp handle_selected(group_panel, radio) do
    WxMaterial.Components.RadioGroup.handle_option_selected(group_panel, radio)
  end

  def handle_event("mouse_enter", radio, _props) do
    try do
      if not :wx.is_null(radio) do
        :wxRadioButton.setForegroundColour(radio, {92, 6, 28})
        :wxWindow.refresh(radio)
      end
    rescue
      _ -> :ok
    end
  end

  def handle_event("mouse_leave", radio, _props) do
    try do
      if not :wx.is_null(radio) do
        :wxRadioButton.setForegroundColour(radio, {33, 33, 33})
        :wxWindow.refresh(radio)
      end
    rescue
      _ -> :ok
    end
  end

  def handle_event(_event, _radio, _props), do: :ok
end
