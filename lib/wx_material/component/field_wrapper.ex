defmodule WxMaterial.Components.FieldWrapper do
  @moduledoc """
  Agrupa uma label descritiva acima de um campo de formulário nativo ou customizado.
  """
  alias WxMaterial.Node
  import Bitwise

  @wxVERTICAL 8
  @wxLEFT 16
  @wxRIGHT 32
  @wxTOP 64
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
  def render(parent, props, mount_children_fn) do
    label_text = Map.get(props, :label, "")

    field_panel = :wxPanel.new(parent)
    field_sizer = :wxBoxSizer.new(@wxVERTICAL)
    :wxWindow.setSizer(field_panel, field_sizer)
    
    # Fundo branco para misturar com as abas
    :wxWindow.setBackgroundColour(field_panel, {255, 255, 255}) 

    # 1. Label Padronizada
    label_widget = :wxStaticText.new(field_panel, -1, String.to_charlist(label_text))
    :wxWindow.setForegroundColour(label_widget, {117, 117, 117}) # Cinza Material
    :wxSizer.add(field_sizer, label_widget, flag: @wxEXPAND ||| @wxLEFT ||| @wxRIGHT ||| @wxTOP, border: 2)

    # 2. O campo interno
    children_widgets = mount_children_fn.(field_panel)
    Enum.each(children_widgets, fn {child_widget, _child_props} ->
      :wxSizer.add(field_sizer, child_widget, proportion: 0, flag: @wxEXPAND ||| @wxALL, border: 4)
    end)

    :wxSizer.fit(field_sizer, field_panel)

    # Executa o callback de referência (ref)
    if ref_fun = Map.get(props, :ref) do
      if is_function(ref_fun, 1) do
        ref_fun.(field_panel)
      end
    end

    field_panel
  end
end
