defmodule WxMaterial.Components.Row do
  @moduledoc """
  Contêiner Flexbox Horizontal (Row).
  Organiza os filhos horizontalmente de forma declarativa.
  """
  alias WxMaterial.Node
  import Bitwise

  @wxHORIZONTAL 4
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

  # Função de renderização (impura, chama :wx)
  def render(parent, _props, mount_children_fn) do
    row_panel = :wxPanel.new(parent)

    row_sizer = :wxBoxSizer.new(@wxHORIZONTAL)
    :wxWindow.setSizer(row_panel, row_sizer)

    # Monta os filhos
    children_widgets = mount_children_fn.(row_panel)

    # Adiciona ao sizer
    Enum.each(children_widgets, fn {child_widget, child_props} ->
      proportion = Map.get(child_props, :proportion, 0)
      flag = Map.get(child_props, :flag, @wxEXPAND ||| @wxALL)
      border = Map.get(child_props, :border, 5)

      :wxSizer.add(row_sizer, child_widget, proportion: proportion, flag: flag, border: border)
    end)

    :wxWindow.layout(row_panel)

    row_panel
  end
end
