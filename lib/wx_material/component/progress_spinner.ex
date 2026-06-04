defmodule WxMaterial.Components.ProgressSpinner do
  alias WxMaterial.Node

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  def render(parent, props, _mount_children_fn) do
    mode = Map.get(props, :mode, :determinate)
    value = Map.get(props, :value, 0)
    diameter = Map.get(props, :diameter, 48)
    stroke_width = Map.get(props, :stroke_width, 4)
    color = Map.get(props, :color, {92, 6, 28})
    track_color = Map.get(props, :track_color, {224, 224, 224})

    panel = :wxPanel.new(parent, size: {diameter, diameter})
    :wxWindow.setBackgroundColour(panel, {255, 255, 255})

    state = %{
      mode: mode,
      value: value,
      diameter: diameter,
      stroke_width: stroke_width,
      color: color,
      track_color: track_color,
      rotation: 0
    }

    :persistent_term.put({:spinner, panel}, state)

    :wxWindow.connect(panel, :paint, callback: fn _w, _e ->
      paint_spinner(panel)
    end)

    if mode == :indeterminate do
      start_spinner_animation(panel)
    end

    panel
  end

  defp start_spinner_animation(panel) do
    wx_env = :wx.get_env()
    spawn_link(fn ->
      :wx.set_env(wx_env)
      spinner_animation_loop(panel)
    end)
  end

  defp spinner_animation_loop(panel) do
    Process.sleep(50)
    try do
      if not :wx.is_null(panel) do
        state = :persistent_term.get({:spinner, panel})

        if state do
          new_rotation = rem(state.rotation + 30, 360)
          state = %{state | rotation: new_rotation}
          :persistent_term.put({:spinner, panel}, state)
          :wxWindow.refresh(panel)
        end

        spinner_animation_loop(panel)
      end
    rescue
      _ -> :ok
    end
  end

  defp paint_spinner(panel) do
    state = :persistent_term.get({:spinner, panel})

    if state do
      dc = :wxPaintDC.new(panel)

      try do
        cx = state.diameter / 2
        cy = cx
        radius = cx - state.stroke_width / 2

        draw_track(dc, cx, cy, radius, state)
        draw_progress(dc, cx, cy, radius, state)
      after
        :wxPaintDC.destroy(dc)
      end
    end
  end

  defp draw_track(dc, cx, cy, radius, state) do
    track_pen = :wxPen.new(state.track_color, width: state.stroke_width)
    :wxDC.setPen(dc, track_pen)
    :wxDC.setBrush(dc, :wxBrush.new({255, 255, 255}, style: 1))
    :wxDC.drawCircle(dc, {cx, cy}, radius)
  end

  defp draw_progress(dc, cx, cy, radius, state) do
    progress_pen = :wxPen.new(state.color, width: state.stroke_width)
    :wxDC.setPen(dc, progress_pen)
    :wxDC.setBrush(dc, :wxBrush.new({255, 255, 255}, style: 1))

    case state.mode do
      :determinate ->
        draw_determinate_arc(dc, cx, cy, radius, state.value)

      :indeterminate ->
        draw_indeterminate_arc(dc, cx, cy, radius, state.rotation)
    end
  end

  defp draw_determinate_arc(dc, cx, cy, radius, value) do
    progress = max(0, min(100, value))
    angle = :math.pi() / 2 - (progress / 100) * 2 * :math.pi()

    start_x = cx + radius * :math.cos(:math.pi() / 2)
    start_y = cy - radius * :math.sin(:math.pi() / 2)
    end_x = cx + radius * :math.cos(angle)
    end_y = cy - radius * :math.sin(angle)

    if progress > 0 do
      :wxDC.drawArc(dc, {start_x, start_y}, {end_x, end_y}, {cx, cy})
    end
  end

  defp draw_indeterminate_arc(dc, cx, cy, radius, rotation) do
    rot_rad = rotation * :math.pi() / 180
    arc_span = :math.pi() / 2

    start_angle = rot_rad + arc_span / 2
    end_angle = rot_rad - arc_span / 2

    start_x = cx + radius * :math.cos(start_angle)
    start_y = cy - radius * :math.sin(start_angle)
    end_x = cx + radius * :math.cos(end_angle)
    end_y = cy - radius * :math.sin(end_angle)

    :wxDC.drawArc(dc, {start_x, start_y}, {end_x, end_y}, {cx, cy})
  end
end
