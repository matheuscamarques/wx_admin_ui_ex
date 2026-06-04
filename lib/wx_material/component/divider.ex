defmodule WxMaterial.Components.Divider do
  @moduledoc """
  Componente divisor visual (Material Design Divider).
  Suporta orientação vertical/horizontal e estilo inset.
  """
  alias WxMaterial.Node

  @wxHORIZONTAL 4
  @wxVERTICAL 8
  @wxEXPAND 8192

  # API Pura
  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  def render(parent, props, _mount_children_fn) do
    vertical = Map.get(props, :vertical, false)
    inset = Map.get(props, :inset, false)

    # Cor e estilo do divisor
    line_style = if vertical, do: @wxVERTICAL, else: @wxHORIZONTAL

    # Criamos um painel contêiner para gerenciar o layout do inset e garantir
    # o comportamento correto do sizer.
    panel = :wxPanel.new(parent)
    :wxWindow.setBackgroundColour(panel, {255, 255, 255}) # Fundo padrão

    # Criamos a linha estática física
    line = :wxStaticLine.new(panel, style: line_style)
    # Definimos uma cor cinza clara suave para o divisor (Material Design)
    :wxWindow.setBackgroundColour(line, {224, 224, 224})
    :wxWindow.setForegroundColour(line, {224, 224, 224})

    # O sizer do painel divisor segue a mesma orientação para alinhar o inset e a linha
    sizer_orientation = if vertical, do: @wxVERTICAL, else: @wxHORIZONTAL
    sizer = :wxBoxSizer.new(sizer_orientation)
    :wxWindow.setSizer(panel, sizer)

    if inset do
      if vertical do
        # Inset vertical: margens acima e abaixo
        :wxSizer.add(sizer, 0, 8)
        :wxSizer.add(sizer, line, proportion: 1, flag: @wxEXPAND)
        :wxSizer.add(sizer, 0, 8)
      else
        # Inset horizontal: margem no início (geralmente 72px no Material Design)
        :wxSizer.add(sizer, 72, 0)
        :wxSizer.add(sizer, line, proportion: 1, flag: @wxEXPAND)
      end
    else
      :wxSizer.add(sizer, line, proportion: 1, flag: @wxEXPAND)
    end

    # Define o tamanho mínimo do painel
    if vertical do
      :wxWindow.setMinSize(panel, {1, -1})
    else
      :wxWindow.setMinSize(panel, {-1, 1})
    end

    :wxWindow.layout(panel)
    panel
  end
end
