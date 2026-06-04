defmodule WxMaterial.Components.Stepper do
  @moduledoc """
  Passos sequenciais (Stepper).
  Similar ao <mat-stepper> do Angular Material.
  Gerencia estado de passo atual via process dictionary.
  """
  alias WxMaterial.Node
  import Bitwise

  @wxVERTICAL 8
  @wxHORIZONTAL 4
  @wxEXPAND 8192
  @wxALIGN_CENTER_VERTICAL 256

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  def render(parent, props, _mount_children_fn) do
    steps = Map.get(props, :steps, [])
    orientation = Map.get(props, :orientation, :vertical)
    _linear = Map.get(props, :linear, false)

    main_sizer_dir = if orientation == :horizontal, do: @wxHORIZONTAL, else: @wxVERTICAL
    step_header_flag = if orientation == :horizontal, do: @wxEXPAND, else: @wxEXPAND

    panel = :wxPanel.new(parent)
    :wxWindow.setBackgroundColour(panel, {255, 255, 255})

    main_sizer = :wxBoxSizer.new(main_sizer_dir)
    :wxWindow.setSizer(panel, main_sizer)

    current_step = Process.get({:stepper, panel}, 0)

    steps
    |> Enum.with_index()
    |> Enum.each(fn {step, idx} ->
      label = Map.get(step, :label, "Passo #{idx + 1}")
      description = Map.get(step, :description, "")
      content_fn = Map.get(step, :content, fn _ -> nil end)

      {:ok, step_panel} = render_step(panel, idx, label, description, content_fn, current_step, idx == current_step)

      sizer = :wxBoxSizer.new(@wxVERTICAL)
      :wxSizer.add(sizer, step_panel, proportion: 1, flag: @wxEXPAND, border: 2)

      unless idx == length(steps) - 1 do
        line = :wxPanel.new(panel, size: {2, 16})
        :wxWindow.setBackgroundColour(line, (if idx < current_step, do: {25, 118, 210}, else: {189, 189, 189}))
        step_sizer_for_line = :wxBoxSizer.new(@wxHORIZONTAL)
        :wxSizer.add(step_sizer_for_line, line, proportion: 0, flag: @wxALIGN_CENTER_VERTICAL, border: 0)
        :wxWindow.setSizer(line, step_sizer_for_line)
        :wxWindow.layout(line)
        :wxSizer.add(sizer, line, proportion: 0, flag: @wxEXPAND, border: 2)
      end

      :wxSizer.add(main_sizer, sizer, proportion: 0, flag: step_header_flag ||| 16, border: 4)
    end)

    :wxWindow.layout(panel)
    panel
  end

  defp render_step(parent, idx, label, description, content_fn, current_step, is_active) do
    step_panel = :wxPanel.new(parent)
    step_sizer = :wxBoxSizer.new(@wxVERTICAL)
    :wxWindow.setSizer(step_panel, step_sizer)
    :wxWindow.setBackgroundColour(step_panel, {255, 255, 255})

    header = :wxPanel.new(step_panel)
    :wxWindow.setBackgroundColour(header, {255, 255, 255})
    header_sizer = :wxBoxSizer.new(@wxHORIZONTAL)
    :wxWindow.setSizer(header, header_sizer)

    circle_color = cond do
      idx < current_step -> {25, 118, 210}
      is_active -> {25, 118, 210}
      true -> {189, 189, 189}
    end

    circle_label = cond do
      idx < current_step -> "✓"
      is_active -> "#{idx + 1}"
      true -> "#{idx + 1}"
    end

    circle = :wxStaticText.new(header, -1, String.to_charlist(circle_label))
    circle_font = :wxFont.new(12, 74, 90, 92)
    :wxWindow.setFont(circle, circle_font)
    :wxWindow.setForegroundColour(circle, circle_color)
    :wxWindow.setMinSize(circle, {24, 24})
    :wxSizer.add(header_sizer, circle, proportion: 0, flag: @wxALIGN_CENTER_VERTICAL ||| 8, border: 8)

    text_sizer = :wxBoxSizer.new(@wxVERTICAL)
    label_text = :wxStaticText.new(header, -1, String.to_charlist(label))
    label_font = :wxFont.new(11, 74, 90, if(is_active, do: 92, else: 90))
    :wxWindow.setFont(label_text, label_font)
    :wxWindow.setForegroundColour(label_text, if(is_active, do: {25, 118, 210}, else: {97, 97, 97}))
    :wxSizer.add(text_sizer, label_text, proportion: 0, flag: 0, border: 0)

    if description != "" do
      desc_text = :wxStaticText.new(header, -1, String.to_charlist(description))
      desc_font = :wxFont.new(9, 74, 90, 90)
      :wxWindow.setFont(desc_text, desc_font)
      :wxWindow.setForegroundColour(desc_text, {158, 158, 158})
      :wxSizer.add(text_sizer, desc_text, proportion: 0, flag: 0, border: 0)
    end

    :wxSizer.add(header_sizer, text_sizer, proportion: 1, flag: @wxALIGN_CENTER_VERTICAL ||| @wxEXPAND, border: 4)

    :wxSizer.add(step_sizer, header, proportion: 0, flag: @wxEXPAND, border: 0)

    if is_active do
      content = content_fn.(step_panel)
      if content do
        content_widget = WxMaterial.UI.mount(content, parent: step_panel, wx_env: Process.get(:wx_env))
        :wxSizer.add(step_sizer, content_widget, proportion: 0, flag: @wxEXPAND ||| 16, border: 8)
      end
    end

    :wxWindow.layout(step_panel)
    {:ok, step_panel}
  end
end
