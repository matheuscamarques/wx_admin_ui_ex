defmodule WxMaterial.Components.Text do
  @moduledoc """
  Componente de tipografia imitando o Material Design.
  """
  alias WxMaterial.Node

  @wxFONTFAMILY_SWISS 74
  @wxFONTSTYLE_NORMAL 90
  @wxFONTWEIGHT_NORMAL 90
  @wxFONTWEIGHT_LIGHT 91
  @wxFONTWEIGHT_BOLD 92

  # API Pura
  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  # Função de renderização (impura, chama :wx)
  def render(parent, props, _mount_children_fn) do
    content = Map.fetch!(props, :content)
    variant = Map.get(props, :variant, :body)

    # Cria o widget de texto estático
    static_text = :wxStaticText.new(parent, -1, String.to_charlist(content))

    # Aplica as regras de fonte
    aplicar_tipografia(static_text, variant)

    # Permite customizar a cor do texto se fornecido nas props
    if fg_color = Map.get(props, :foreground_colour) do
      :wxWindow.setForegroundColour(static_text, fg_color)
    end

    # Conecta o evento de redimensionamento do pai para que o texto se adapte responsivamente
    :wxWindow.connect(parent, :size, [skip: true])

    # Executa o embrulho inicial
    wrap_text(parent, static_text)

    # Registra o evento de redimensionamento no loop do motor de UI
    WxMaterial.UI.register_event(parent, "size", fn _widget, _raw_event ->
      wrap_text(parent, static_text)
    end)

    static_text
  end

  # Embrulha o texto estático baseado na largura útil do viewport
  defp wrap_text(parent, static_text) do
    try do
      if not :wx.is_null(parent) and not :wx.is_null(static_text) do
        frame_width = get_top_parent_width(parent)
        # Se a janela for o frame principal (largura > 350), deduz o sidebar (250) e margens (60)
        wrap_width = if frame_width > 350, do: max(frame_width - 250 - 60, 200), else: max(frame_width - 30, 100)
        :wxStaticText.wrap(static_text, wrap_width)
        :wxWindow.layout(parent)
      end
    rescue
      _ -> :ok
    end
  end

  defp get_top_parent_width(window) do
    case :wxWindow.getParent(window) do
      {:wx_ref, _, _, _} = parent ->
        if :wx.is_null(parent) do
          {w, _} = :wxWindow.getSize(window)
          w
        else
          get_top_parent_width(parent)
        end
      _ ->
        {w, _} = :wxWindow.getSize(window)
        w
    end
  end

  # --- Regras de Tipografia ---

  defp aplicar_tipografia(widget, :headline) do
    font = :wxFont.new(24, @wxFONTFAMILY_SWISS, @wxFONTSTYLE_NORMAL, @wxFONTWEIGHT_BOLD)
    :wxWindow.setFont(widget, font)
    :wxWindow.setForegroundColour(widget, {92, 6, 28}) # Bordo / Burgundy
  end

  defp aplicar_tipografia(widget, :body) do
    font = :wxFont.new(12, @wxFONTFAMILY_SWISS, @wxFONTSTYLE_NORMAL, @wxFONTWEIGHT_NORMAL)
    :wxWindow.setFont(widget, font)
    :wxWindow.setForegroundColour(widget, {50, 50, 50}) # Cinza escuro/carvão
  end

  defp aplicar_tipografia(widget, :caption) do
    font = :wxFont.new(10, @wxFONTFAMILY_SWISS, @wxFONTSTYLE_NORMAL, @wxFONTWEIGHT_LIGHT)
    :wxWindow.setFont(widget, font)
    :wxWindow.setForegroundColour(widget, {110, 110, 110}) # Cinza médio
  end
end
