defmodule WxMaterial.Components.ScrolledWindow do
  @moduledoc """
  Painel de rolagem funcional (wrapper para :wxScrolledWindow).
  """
  alias WxMaterial.Node
  import Bitwise

  @wxVERTICAL 8
  @wxEXPAND 8192
  @wxALL 240

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  def render(parent, props, mount_children_fn) do
    page_panel = :wxScrolledWindow.new(parent)
    :wxWindow.setBackgroundColour(page_panel, {255, 255, 255})
    :wxScrolledWindow.setScrollRate(page_panel, 0, 10)

    sizer = :wxBoxSizer.new(@wxVERTICAL)
    :wxWindow.setSizer(page_panel, sizer)

    children_widgets = mount_children_fn.(page_panel)

    Enum.each(children_widgets, fn {child_widget, child_props} ->
      proportion = Map.get(child_props, :proportion, 0)
      flag = Map.get(child_props, :flag, @wxEXPAND ||| @wxALL)
      border = Map.get(child_props, :border, 8)

      :wxSizer.add(sizer, child_widget, proportion: proportion, flag: flag, border: border)
    end)

    # Conecta o evento de tamanho para ajustar a área virtual
    :wxScrolledWindow.connect(page_panel, :size)
    WxMaterial.UI.register_event(page_panel, "size", fn panel, _raw_event ->
      :wxWindow.layout(panel)
      :wxScrolledWindow.fitInside(panel)
    end)

    # Executa o callback de referência (ref)
    if ref_fun = Map.get(props, :ref) do
      if is_function(ref_fun, 1) do
        ref_fun.(page_panel)
      end
    end

    :wxWindow.layout(page_panel)
    page_panel
  end
end
