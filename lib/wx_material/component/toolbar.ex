defmodule WxMaterial.Components.Toolbar do
  @moduledoc """
  Barra de ferramentas superior (Toolbar).
  Similar ao <mat-toolbar> do Angular Material.
  """
  alias WxMaterial.Node
  import Bitwise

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

  def render(parent, props, mount_children_fn) do
    color = Map.get(props, :color, {92, 6, 28})
    _text_color = Map.get(props, :text_color, {255, 255, 255})
    height = Map.get(props, :height, 56)

    panel = :wxPanel.new(parent)
    :wxWindow.setBackgroundColour(panel, color)
    :wxWindow.setMinSize(panel, {-1, height})

    sizer = :wxBoxSizer.new(@wxHORIZONTAL)
    :wxWindow.setSizer(panel, sizer)

    children_widgets = mount_children_fn.(panel)

    Enum.each(children_widgets, fn {child_widget, child_props} ->
      is_title = Map.get(child_props, :is_title, false)
      if is_title do
        :wxSizer.add(sizer, child_widget, proportion: 1, flag: @wxALIGN_CENTER_VERTICAL ||| @wxEXPAND, border: 0)
      else
        :wxSizer.add(sizer, child_widget, proportion: 0, flag: @wxALIGN_CENTER_VERTICAL, border: 0)
      end
    end)

    :wxWindow.layout(panel)
    panel
  end
end

defmodule WxMaterial.Components.ToolbarTitle do
  @moduledoc """
  Título dentro de uma Toolbar.
  """
  alias WxMaterial.Node

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props) |> Map.put(:is_title, true),
      children: children
    }
  end

  def render(parent, props, _mount_children_fn) do
    content = Map.get(props, :content, "")
    font_size = Map.get(props, :font_size, 16)

    label = :wxStaticText.new(parent, -1, String.to_charlist(content))
    font = :wxFont.new(font_size, 74, 90, 92)
    :wxWindow.setFont(label, font)
    :wxWindow.setForegroundColour(label, {255, 255, 255})
    label
  end
end

defmodule WxMaterial.Components.ToolbarSpacer do
  @moduledoc """
  Espaçador flexível dentro de uma Toolbar.
  """
  alias WxMaterial.Node

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  def render(parent, _props, _mount_children_fn) do
    :wxPanel.new(parent, size: {0, 0})
  end
end
