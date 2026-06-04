defmodule WxMaterial.Components.Slider do
  @moduledoc """
  Seletor de valor numérico por intervalo (Slider).
  Similar ao <mat-slider> do Angular Material e <input type="range"> nativo.
  """
  alias WxMaterial.Node
  import Bitwise

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  def render(parent, props, _mount_children_fn) do
    min = Map.get(props, :min, 0)
    max = Map.get(props, :max, 100)
    value = Map.get(props, :value, 0)
    _step = Map.get(props, :step, 1)
    label = Map.get(props, :label, "")
    _show_ticks = Map.get(props, :show_ticks, false)
    discrete = Map.get(props, :discrete, false)
    disabled = Map.get(props, :disabled, false)
    form_pid = Map.get(props, :form_pid)
    field_name = Map.get(props, :field_name)

    panel = :wxPanel.new(parent)
    :wxWindow.setBackgroundColour(panel, {255, 255, 255})

    sizer = :wxBoxSizer.new(8)
    :wxWindow.setSizer(panel, sizer)

    wxslider = :wxSlider.new(panel, -1, value, min, max,
      style: 4 ||| 64)

    :wxSlider.connect(wxslider, :command_slider_updated)
    :wxSlider.connect(wxslider, :command_slider_changed)

    :wxWindow.setMinSize(wxslider, {200, -1})

    if disabled do
      :wxWindow.disable(wxslider)
    end

    if label != "" do
      label_text = :wxStaticText.new(panel, -1, String.to_charlist(label))
      font = :wxFont.new(10, 74, 90, 90)
      :wxWindow.setFont(label_text, font)
      :wxWindow.setForegroundColour(label_text, {110, 110, 110})
      :wxSizer.add(sizer, label_text, proportion: 0, flag: 128, border: 0)
    end

    value_text = :wxStaticText.new(panel, -1, String.to_charlist(to_string(value)))
    font_val = :wxFont.new(11, 74, 90, 92)
    :wxWindow.setFont(value_text, font_val)
    :wxWindow.setForegroundColour(value_text, {92, 6, 28})

    :wxSizer.add(sizer, wxslider, proportion: 1, flag: 128 ||| 8192, border: 0)
    :wxSizer.add(sizer, value_text, proportion: 0, flag: 128, border: 0)

    Process.put({wxslider, :value_text_ref}, value_text)
    if not discrete, do: :wxWindow.hide(value_text)

    if form_pid && field_name do
      WxMaterial.Components.FormContext.register_field(form_pid, field_name, {self(), wxslider})
    end

    WxMaterial.UI.register_event(wxslider, "slider_updated", fn ->
      current_val = :wxSlider.getValue(wxslider)
      update_value_display(wxslider, current_val, discrete)
      notify_change(wxslider, current_val, props)
    end)

    WxMaterial.UI.register_event(wxslider, "slider_changed", fn ->
      current_val = :wxSlider.getValue(wxslider)
      update_value_display(wxslider, current_val, discrete)
      notify_change(wxslider, current_val, props)
    end)

    :wxWindow.layout(panel)
    panel
  end

  defp update_value_display(slider, value, discrete) do
    value_text = Process.get({slider, :value_text_ref})

    if value_text && not :wx.is_null(value_text) do
      :wxStaticText.setLabel(value_text, String.to_charlist(to_string(value)))

      if discrete do
        :wxWindow.show(value_text)
      end

      :wxWindow.refresh(value_text)
    end
  end

  defp notify_change(_slider, value, props) do
    if on_change = Map.get(props, :on_change) do
      if is_function(on_change, 1) do
        on_change.(value)
      end
    end

    form_pid = Map.get(props, :form_pid)
    field_name = Map.get(props, :field_name)

    if form_pid && field_name do
      WxMaterial.Components.FormContext.update_field(form_pid, field_name, value)
    end
  end
end
