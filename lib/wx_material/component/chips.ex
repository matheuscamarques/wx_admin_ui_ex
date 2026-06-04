defmodule WxMaterial.Components.ChipSet do
  @moduledoc "Contêiner para agrupar chips estáticos ou interativos."
  alias WxMaterial.Node

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  def render(parent, props, mount_children_fn) do
    panel = :wxPanel.new(parent)
    :wxWindow.setBackgroundColour(panel, {255, 255, 255})

    stacked = Map.get(props, :stacked, false)
    sizer_orientation = if stacked, do: 8, else: 4 # wxVERTICAL = 8, wxHORIZONTAL = 4
    sizer = :wxBoxSizer.new(sizer_orientation)
    :wxWindow.setSizer(panel, sizer)

    children_widgets = mount_children_fn.(panel)

    Enum.each(children_widgets, fn {child_widget, child_props} ->
      proportion = Map.get(child_props, :proportion, 0)
      flag = Map.get(child_props, :flag, 240) # wxALL = 240
      border = Map.get(child_props, :border, 4)

      :wxSizer.add(sizer, child_widget, proportion: proportion, flag: flag, border: border)
    end)

    :wxWindow.layout(panel)
    panel
  end
end

defmodule WxMaterial.Components.ChipListbox do
  @moduledoc "Contêiner de seleção para múltiplos ou um único chip."
  alias WxMaterial.Node

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  def render(parent, props, mount_children_fn) do
    WxMaterial.Components.ChipSet.render(parent, props, mount_children_fn)
  end
end

defmodule WxMaterial.Components.ChipGrid do
  @moduledoc "Contêiner de grid de chips integrado a inputs de entrada de texto."
  alias WxMaterial.Node

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  def render(parent, props, mount_children_fn) do
    WxMaterial.Components.ChipSet.render(parent, props, mount_children_fn)
  end
end

defmodule WxMaterial.Components.Chip do
  @moduledoc "Chip estático padrão."
  alias WxMaterial.Node

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props) |> Map.put(:type, :static),
      children: children
    }
  end

  def render(parent, props, _mount_children_fn) do
    WxMaterial.Components.ChipsHelper.render_chip(parent, props)
  end
end

defmodule WxMaterial.Components.ChipOption do
  @moduledoc "Chip de seleção (interativo, selecionável)."
  alias WxMaterial.Node

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props) |> Map.put(:type, :option),
      children: children
    }
  end

  def render(parent, props, _mount_children_fn) do
    WxMaterial.Components.ChipsHelper.render_chip(parent, props)
  end
end

defmodule WxMaterial.Components.ChipRow do
  @moduledoc "Chip de grid com botão de remoção."
  alias WxMaterial.Node

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props) |> Map.put(:type, :row) |> Map.put_new(:removable, true),
      children: children
    }
  end

  def render(parent, props, _mount_children_fn) do
    WxMaterial.Components.ChipsHelper.render_chip(parent, props)
  end
end

defmodule WxMaterial.Components.ChipsHelper do
  @moduledoc "Helper para desenhar e tratar cliques de chips."

  def render_chip(parent, props) do
    label = Map.get(props, :label, "")
    avatar = Map.get(props, :avatar)
    removable = Map.get(props, :removable, false)

    # Calcula largura dinâmica aproximada
    charlist = String.to_charlist(label)
    text_len = length(charlist)
    avatar_width = if avatar, do: 20, else: 0
    remove_width = if removable, do: 20, else: 0
    width = max(text_len * 8 + 24 + avatar_width + remove_width, 60)
    height = 32

    panel = :wxPanel.new(parent, size: {width, height})
    :wxWindow.setMinSize(panel, {width, height})

    wx_env = :wx.get_env()

    # Paint event
    :wxPanel.connect(panel, :paint, [
      callback: fn _event, _obj ->
        :wx.set_env(wx_env)
        dc = :wxPaintDC.new(panel)
        {w, h} = :wxWindow.getSize(panel)

        try do
          # Busca propriedades atualizadas do motor
          events = Process.get(:wx_material_events) || %{}
          current_props = Map.get(events, {panel, :__props__}, props)

          disabled = Map.get(current_props, :disabled, false)
          selected = Map.get(current_props, :selected, false)
          avatar = Map.get(current_props, :avatar)
          removable = Map.get(current_props, :removable, false)
          label = Map.get(current_props, :label, "")

          bg_color =
            cond do
              disabled -> {224, 224, 224}
              selected -> {92, 6, 28} # burgundy
              true -> {240, 240, 240}
            end

          border_color =
            cond do
              disabled -> {200, 200, 200}
              selected -> {92, 6, 28}
              true -> {210, 210, 215}
            end

          text_color =
            cond do
              disabled -> {140, 140, 140}
              selected -> {255, 255, 255}
              true -> {33, 33, 33}
            end

          brush = :wxBrush.new(bg_color)
          pen = :wxPen.new(border_color, [{:width, 1}])
          :wxPaintDC.setBrush(dc, brush)
          :wxPaintDC.setPen(dc, pen)

          :wxPaintDC.drawRoundedRectangle(dc, {0, 0}, {w, h}, 15.0)

          :wxBrush.destroy(brush)
          :wxPen.destroy(pen)

          font = :wxFont.new(10, 74, 90, 90)
          :wxPaintDC.setFont(dc, font)
          :wxPaintDC.setTextForeground(dc, text_color)

          # Avatar
          avatar_offset =
            if avatar do
              :wxPaintDC.drawText(dc, String.to_charlist(avatar), {8, 7})
              22
            else
              0
            end

          # Remove Button
          remove_offset =
            if removable do
              :wxPaintDC.setTextForeground(dc, if(selected, do: {245, 245, 245}, else: {120, 120, 120}))
              :wxPaintDC.drawText(dc, ~c"x", {w - 18, 6})
              18
            else
              0
            end

          # Text
          {tw, th} = :wxPaintDC.getTextExtent(dc, String.to_charlist(label))
          space_left = w - avatar_offset - remove_offset
          tx = avatar_offset + div(space_left - tw, 2)
          ty = div(h - th, 2)

          :wxPaintDC.setTextForeground(dc, text_color)
          :wxPaintDC.drawText(dc, String.to_charlist(label), {tx, ty})

          :wxFont.destroy(font)
        rescue
          _ -> :ok
        end

        :wxPaintDC.destroy(dc)
      end
    ])

    # Mouse connect
    :wxPanel.connect(panel, :left_up)
    WxMaterial.UI.register_event(panel, "left_up", fn panel_obj, raw_event ->
      events = Process.get(:wx_material_events) || %{}
      current_props = Map.get(events, {panel_obj, :__props__}, props)
      handle_mouse_up(panel_obj, raw_event, current_props)
    end)

    panel
  end

  def handle_mouse_up(panel, {:wx, _, _, _, mouse_event}, props) when is_tuple(mouse_event) and elem(mouse_event, 0) == :wxMouse and elem(mouse_event, 1) == :left_up do
    x = elem(mouse_event, 2)
    disabled = Map.get(props, :disabled, false)
    removable = Map.get(props, :removable, false)
    selected = Map.get(props, :selected, false)
    type = Map.get(props, :type)

    unless disabled do
      {w, _h} = :wxWindow.getSize(panel)

      if removable && x >= w - 24 do
        if on_removed = Map.get(props, :on_removed) do
          if is_function(on_removed, 0), do: on_removed.()
        end
      else
        if type == :option do
          new_selected = !selected
          
          # Atualiza as propriedades no motor de eventos para que o paint pegue o valor atualizado
          events = Process.get(:wx_material_events) || %{}
          updated_props = Map.put(props, :selected, new_selected)
          events = Map.put(events, {panel, :__props__}, updated_props)
          Process.put(:wx_material_events, events)
          
          # Força o repintura
          :wxWindow.refresh(panel)

          if on_change = Map.get(props, :on_change) do
            if is_function(on_change, 1), do: on_change.(new_selected)
          end
        end
      end
    end
  end

  def handle_mouse_up(_panel, _event, _props), do: :ok
end
