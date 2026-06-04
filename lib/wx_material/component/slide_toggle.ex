defmodule WxMaterial.Components.SlideToggle do
  @moduledoc """
  Interruptor on/off visual (SlideToggle).
  Similar ao <mat-slide-toggle> do Angular Material.
  Comporta-se como uma checkbox, mas com estilo visual de interruptor.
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
    label = Map.get(props, :label, "")
    checked = Map.get(props, :checked, false)
    disabled = Map.get(props, :disabled, false)
    color = Map.get(props, :color, {92, 6, 28})
    label_position = Map.get(props, :label_position, :after)
    form_pid = Map.get(props, :form_pid)
    field_name = Map.get(props, :field_name)

    panel = :wxPanel.new(parent)
    :wxWindow.setBackgroundColour(panel, {255, 255, 255})

    sizer = :wxBoxSizer.new(4)
    :wxWindow.setSizer(panel, sizer)

    toggle = :wxToggleButton.new(panel, -1, String.to_charlist(label))
    :wxToggleButton.connect(toggle, :command_button_clicked)

    :wxWindow.setMinSize(toggle, {-1, 28})

    update_toggle_style(toggle, checked, color)

    if checked do
      :wxToggleButton.setValue(toggle, true)
    end

    if disabled do
      :wxWindow.disable(toggle)
    end

    if label_position == :before do
      :wxSizer.add(sizer, toggle, proportion: 0, flag: 128, border: 0)
    else
      :wxSizer.add(sizer, toggle, proportion: 0, flag: 128, border: 0)
    end

    if form_pid && field_name do
      WxMaterial.Components.FormContext.register_field(form_pid, field_name, {self(), toggle})
    end

    WxMaterial.UI.register_event(toggle, "click", fn ->
      new_checked = :wxToggleButton.getValue(toggle)
      update_toggle_style(toggle, new_checked, color)

      if on_change = Map.get(props, :on_change) do
        if is_function(on_change, 1) do
          on_change.(new_checked)
        end
      end

      if form_pid && field_name do
        WxMaterial.Components.FormContext.update_field(form_pid, field_name, new_checked)
      end
    end)

    :wxWindow.layout(panel)
    panel
  end

  defp update_toggle_style(toggle, checked, color) do
    if checked do
      :wxToggleButton.setBackgroundColour(toggle, color)
      :wxToggleButton.setForegroundColour(toggle, {255, 255, 255})
    else
      :wxToggleButton.setBackgroundColour(toggle, {224, 224, 224})
      :wxToggleButton.setForegroundColour(toggle, {66, 66, 66})
    end

    font = :wxFont.new(10, 74, 90, 90)
    :wxToggleButton.setFont(toggle, font)

    :wxWindow.refresh(toggle)
  end

  def handle_event("mouse_enter", toggle, _props) do
    try do
      if not :wx.is_null(toggle) do
        checked = :wxToggleButton.getValue(toggle)
        if checked do
          :wxToggleButton.setBackgroundColour(toggle, {120, 10, 40})
        else
          :wxToggleButton.setBackgroundColour(toggle, {200, 200, 200})
        end
        :wxWindow.refresh(toggle)
      end
    rescue
      _ -> :ok
    end
  end

  def handle_event("mouse_leave", toggle, props) do
    try do
      if not :wx.is_null(toggle) do
        checked = :wxToggleButton.getValue(toggle)
        color = Map.get(props, :color, {92, 6, 28})
        update_toggle_style(toggle, checked, color)
      end
    rescue
      _ -> :ok
    end
  end

  def handle_event(_event, _toggle, _props), do: :ok
end
