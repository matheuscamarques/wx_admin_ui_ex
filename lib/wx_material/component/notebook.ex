defmodule WxMaterial.Components.Notebook do
  @moduledoc """
  Contêiner de abas funcional (wrapper para :wxNotebook).
  """
  alias WxMaterial.Node

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  def render(parent, props, mount_children_fn) do
    notebook = :wxNotebook.new(parent, -1)
    :wxWindow.setBackgroundColour(notebook, {255, 255, 255})

    # Renderiza as abas (filhos)
    children_widgets = mount_children_fn.(notebook)

    # Associa cada painel filho a uma aba correspondente
    Enum.each(children_widgets, fn {child_widget, child_props} ->
      title = Map.get(child_props, :tab_title, "Aba")
      :wxNotebook.addPage(notebook, child_widget, String.to_charlist(title))
    end)

    # Executa o callback de referência (ref)
    if ref_fun = Map.get(props, :ref) do
      if is_function(ref_fun, 1) do
        ref_fun.(notebook)
      end
    end

    notebook
  end
end
