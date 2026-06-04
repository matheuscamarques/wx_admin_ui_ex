defmodule WxMaterial.Components.Badge do
  @moduledoc """
  Componente Badge (Material Design).
  Adiciona um pequeno círculo de status sobre ou ao lado de um elemento de bloco (botão, texto, etc.).
  """
  alias WxMaterial.Node
  import Bitwise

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

  # Helper para alternar visibilidade externamente
  def set_hidden(container_panel, is_hidden) do
    state = Process.get({container_panel, :badge_state})
    if state do
      if is_hidden do
        :wxWindow.hide(state.badge_panel)
      else
        :wxWindow.show(state.badge_panel)
      end
      :wxWindow.layout(container_panel)
      :wxWindow.refresh(container_panel)
    end
  end

  # Função de renderização (impura, chama :wx)
  def render(parent, props, mount_children_fn) do
    content = Map.get(props, :content, "")
    position = Map.get(props, :position, :above_after) # :above_after, :above_before, :below_after, :below_before
    overlap = Map.get(props, :overlap, true)
    size = Map.get(props, :size, :medium) # :small, :medium, :large
    hidden = Map.get(props, :hidden, false)
    badge_color = Map.get(props, :color, {92, 6, 28}) # burgundy default

    # Define dimensões e fonte com base no tamanho do badge
    {badge_width, font_size} =
      case size do
        :small -> {10, 6}
        :medium -> {20, 8}
        :large -> {26, 10}
      end

    # Cria painel contêiner
    container_panel = :wxPanel.new(parent)
    :wxWindow.setBackgroundColour(container_panel, :wxWindow.getBackgroundColour(parent))

    container_sizer = :wxBoxSizer.new(8)
    :wxWindow.setSizer(container_panel, container_sizer)

    # Monta o filho (host element)
    children_widgets = mount_children_fn.(container_panel)
    {child_widget, _child_props} = List.first(children_widgets)

    # Adiciona margem de segurança ao redor do filho para evitar corte do badge
    border_size = if overlap, do: div(badge_width, 2), else: badge_width
    :wxSizer.add(container_sizer, child_widget, proportion: 1, flag: @wxEXPAND ||| @wxALL, border: border_size)

    # Cria o painel do badge flutuante
    badge_panel = :wxPanel.new(container_panel, style: 2097152) # wxBORDER_NONE
    :wxWindow.setBackgroundColour(badge_panel, :wxWindow.getBackgroundColour(container_panel))

    if hidden do
      :wxWindow.hide(badge_panel)
    end

    # Conecta o evento de desenho (Paint) do Badge de forma síncrona
    wx_env = :wx.get_env()
    :wxPanel.connect(badge_panel, :paint, [
      callback: fn _event, _obj ->
        :wx.set_env(wx_env)
        dc = :wxPaintDC.new(badge_panel)
        {w, h} = :wxWindow.getSize(badge_panel)

        brush = :wxBrush.new(badge_color)
        pen = :wxPen.new({255, 255, 255}, width: 1)

        :wxPaintDC.setBrush(dc, brush)
        :wxPaintDC.setPen(dc, pen)

        radius = div(min(w, h), 2) - 1
        cx = div(w, 2)
        cy = div(h, 2)
        :wxPaintDC.drawCircle(dc, {cx, cy}, radius)

        unless size == :small or content == "" do
          :wxPaintDC.setTextForeground(dc, {255, 255, 255})
          :wxPaintDC.setBackgroundMode(dc, 1) # wxTRANSPARENT mode
          font = :wxFont.new(font_size, 74, 90, 92) # SWISS normal bold
          :wxPaintDC.setFont(dc, font)

          text_str = to_string(content)
          {tw, th} = :wxPaintDC.getTextExtent(dc, String.to_charlist(text_str))
          tx = cx - div(tw, 2)
          ty = cy - div(th, 2)
          :wxPaintDC.drawText(dc, String.to_charlist(text_str), {tx, ty})
          :wxFont.destroy(font)
        end

        :wxPaintDC.destroy(dc)
        :wxPen.destroy(pen)
        :wxBrush.destroy(brush)
      end
    ])

    # Gerencia reposicionamento absoluto do badge baseado no tamanho do contêiner
    :wxPanel.connect(container_panel, :size)
    WxMaterial.UI.register_event(container_panel, "size", fn panel, _raw_event ->
      :wxWindow.layout(panel)
      {w, h} = :wxWindow.getSize(panel)

      # Limites do componente filho (descontando a borda/padding)
      x1 = border_size
      y1 = border_size
      x2 = w - border_size
      y2 = h - border_size

      # Calcula coordenadas absolutas do Badge
      {bx, by} =
        case {position, overlap} do
          {:above_after, true} -> {x2 - div(badge_width, 2), y1 - div(badge_width, 2)}
          {:above_after, false} -> {x2, y1 - badge_width}

          {:above_before, true} -> {x1 - div(badge_width, 2), y1 - div(badge_width, 2)}
          {:above_before, false} -> {x1 - badge_width, y1 - badge_width}

          {:below_after, true} -> {x2 - div(badge_width, 2), y2 - div(badge_width, 2)}
          {:below_after, false} -> {x2, y2}

          {:below_before, true} -> {x1 - div(badge_width, 2), y2 - div(badge_width, 2)}
          {:below_before, false} -> {x1 - badge_width, y2}
        end

      :wxWindow.move(badge_panel, bx, by)
      :wxWindow.setSize(badge_panel, badge_width, badge_width)
    end)

    # Salva o estado para manipulação externa
    Process.put({container_panel, :badge_state}, %{
      badge_panel: badge_panel,
      size: size,
      position: position,
      overlap: overlap
    })

    :wxWindow.layout(container_panel)
    container_panel
  end
end
