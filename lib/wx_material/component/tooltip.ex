defmodule WxMaterial.Components.Tooltip do
  alias WxMaterial.Node
  import Bitwise

  @tooltip_data_key :__tooltip_window__

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  def render(parent, props, mount_children_fn) do
    text = Map.get(props, :text, "")
    position = Map.get(props, :position, :below)
    show_delay = Map.get(props, :show_delay, 500)
    disabled = Map.get(props, :disabled, false)

    children_widgets = mount_children_fn.(parent)
    {child_widget, _} = List.first(children_widgets) || {nil, nil}

    if child_widget && text != "" && not disabled do
      :wxWindow.connect(child_widget, :enter_window)
      :wxWindow.connect(child_widget, :leave_window)

      WxMaterial.UI.register_event(child_widget, "mouse_enter", fn ->
        timer_key = {child_widget, :tooltip_timer}
        existing_timer = Process.get(timer_key)
        if existing_timer, do: :timer.cancel(existing_timer)

        {:ok, timer} = :timer.apply_after(show_delay, __MODULE__, :show_and_store, [child_widget, text, position])
        Process.put(timer_key, timer)
      end)

      WxMaterial.UI.register_event(child_widget, "mouse_leave", fn ->
        timer_key = {child_widget, :tooltip_timer}
        existing_timer = Process.get(timer_key)
        if existing_timer do
          :timer.cancel(existing_timer)
          Process.delete(timer_key)
        end
        hide_tooltip(child_widget)
      end)
    end

    child_widget
  end

  def show_and_store(parent_widget, text, position) do
    wx_env = :persistent_term.get(:wx_env, nil)
    if wx_env, do: :wx.set_env(wx_env)

    if not :wx.is_null(parent_widget) do
      tip = create_tooltip_window(parent_widget, text, position)
      :persistent_term.put({@tooltip_data_key, parent_widget}, tip)
    end
  end

  defp create_tooltip_window(parent_widget, text, position) do
    parent_size = :wxWindow.getSize(parent_widget)
    parent_pos = :wxWindow.getScreenPosition(parent_widget)
    {pw, ph} = parent_pos
    {sw, sh} = parent_size

    tip = :wxPopupWindow.new(:wxWindow.getParent(parent_widget))
    :wxWindow.setBackgroundColour(tip, {97, 97, 97})

    label = :wxStaticText.new(tip, -1, String.to_charlist(text))
    font = :wxFont.new(10, 74, 90, 90)
    :wxWindow.setFont(label, font)
    :wxWindow.setForegroundColour(label, {255, 255, 255})

    sizer = :wxBoxSizer.new(8)
    :wxWindow.setSizer(tip, sizer)
    :wxSizer.add(sizer, label, proportion: 1, flag: 8192 ||| 240, border: 6)

    :wxWindow.fit(tip)

    tip_size = :wxWindow.getSize(tip)
    {tw, th} = tip_size

    {tip_x, tip_y} =
      case position do
        :above -> {pw + div(sw - tw, 2), ph - th - 4}
        :below -> {pw + div(sw - tw, 2), ph + sh + 4}
        :left -> {pw - tw - 4, ph + div(sh - th, 2)}
        :right -> {pw + sw + 4, ph + div(sh - th, 2)}
        _ -> {pw + div(sw - tw, 2), ph + sh + 4}
      end

      :wxWindow.move(tip, tip_x, tip_y)
    :wxWindow.show(tip)
    tip
  end

  defp hide_tooltip(parent_widget) do
    tip = :persistent_term.get({@tooltip_data_key, parent_widget}, nil)
    if tip do
      try do
        if not :wx.is_null(tip), do: :wxWindow.destroy(tip)
      rescue
        _ -> :ok
      end
      :persistent_term.erase({@tooltip_data_key, parent_widget})
    end
  end
end
