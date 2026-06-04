defmodule WxMaterial.Components.Icon do
  @moduledoc """
  Componente de ícone vetorial (Material Design Icon).
  Mapeia nomes de ícones para caracteres Unicode de alta fidelidade e Emojis.
  """
  alias WxMaterial.Node

  @icon_map %{
    "home" => "🏠",
    "add" => "➕",
    "search" => "🔍",
    "settings" => "⚙️",
    "menu" => "☰",
    "close" => "✖️",
    "email" => "✉️",
    "info" => "ℹ️",
    "warning" => "⚠️",
    "error" => "🚨",
    "delete" => "🗑️",
    "folder" => "📁",
    "note" => "📝",
    "description" => "📄",
    "more_vert" => "⋮",
    "dialpad" => "🎛️",
    "voicemail" => "📼",
    "notifications_off" => "🔕",
    "chevron_right" => "▶",
    "chevron_left" => "◀",
    "star" => "⭐",
    "thumb_up" => "👍",
    "pizza" => "🍕",
    "lock" => "🔒"
  }

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  def render(parent, props, _mount_children_fn) do
    name_prop = Map.get(props, :name)
    icon_name = if name_prop, do: to_string(name_prop), else: "info"

    # Mapeia ou mantém o caractere original caso seja um Emoji direto
    icon_char = Map.get(@icon_map, String.trim(icon_name), icon_name)

    label = :wxStaticText.new(parent, -1, String.to_charlist(icon_char))

    # Permite customizar o tamanho do ícone via prop :size
    size = Map.get(props, :size, 14)
    font = :wxFont.new(size, 74, 90, 90) # Swiss, Normal, Regular
    :wxWindow.setFont(label, font)

    # Permite customizar a cor via prop :color
    if color = Map.get(props, :color) do
      :wxWindow.setForegroundColour(label, color)
    end

    label
  end
end
