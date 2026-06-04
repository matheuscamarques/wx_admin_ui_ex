defmodule WxMaterial.Components.Button do
  @moduledoc """
  Botão aprimorado (Material Design).
  Suporta variações de visual (filled, text, tonal, outlined, elevated),
  formas (FAB, mini FAB, circular, estendido) e estados dinâmicos (disabled, progress).
  """
  alias WxMaterial.Node

  # API Pura
  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  # APIs de Modificação Dinâmica
  def set_loading(btn, is_loading) do
    props = Process.get({btn, :button_props}) || %{}
    props = Map.put(props, :show_progress, is_loading)
    Process.put({btn, :button_props}, props)
    update_visual_style(btn, props)
  end

  def set_disabled(btn, is_disabled) do
    props = Process.get({btn, :button_props}) || %{}
    props = Map.put(props, :disabled, is_disabled)
    Process.put({btn, :button_props}, props)
    update_visual_style(btn, props)
  end

  # Função de renderização (impura, chama :wx)
  def render(parent, props, _mount_children_fn) do
    variant = Map.get(props, :variant, :matButton) # :matButton, :matIconButton, :matFab, :matMiniFab
    size_override = Map.get(props, :size)

    # Define dimensões recomendadas para botões circulares
    size =
      case {variant, size_override} do
        {_, size} when not is_nil(size) -> size
        {:matIconButton, nil} -> {40, 40}
        {:matFab, nil} -> {56, 56}
        {:matMiniFab, nil} -> {40, 40}
        _ -> {-1, -1}
      end

    btn = :wxButton.new(parent, -1, size: size)

    # Conecta eventos de clique e hover
    :wxButton.connect(btn, :command_button_clicked)
    :wxButton.connect(btn, :enter_window)
    :wxButton.connect(btn, :leave_window)

    # Salva as propriedades no dicionário de processo
    Process.put({btn, :button_props}, props)

    # Inicializa visual
    update_visual_style(btn, props)

    # Trata evento de clique ou dialog_close
    dialog_close = Map.get(props, :dialog_close)

    cond do
      dialog_close != nil ->
        WxMaterial.UI.register_event(btn, "click", fn ->
          if dialog = find_parent_dialog(btn) do
            result = if dialog_close == true, do: true, else: dialog_close
            WxMaterial.Components.Dialog.close(dialog, result)
          end
        end)

      on_click = Map.get(props, :on_click) ->
        WxMaterial.UI.register_event(btn, "click", on_click)

      true ->
        :ok
    end

    btn
  end

  defp find_parent_dialog(window) do
    if :wx.is_null(window) do
      nil
    else
      if Process.get({window, :dialog_ref}) do
        window
      else
        parent = :wxWindow.getParent(window)
        find_parent_dialog(parent)
      end
    end
  end

  # Eventos de Hover
  def handle_event("mouse_enter", btn, _props) do
    props = Process.get({btn, :button_props}) || %{}
    disabled = Map.get(props, :disabled, false)
    disabled_interactive = Map.get(props, :disabled_interactive, false)

    unless disabled or disabled_interactive do
      appearance = Map.get(props, :appearance, :filled)
      hover_bg =
        case appearance do
          :filled -> {120, 10, 40}
          :tonal -> {220, 195, 200}
          _ -> {245, 245, 245}
        end

      :wxButton.setBackgroundColour(btn, hover_bg)
      :wxButton.refresh(btn)
    end
  end

  def handle_event("mouse_leave", btn, _props) do
    props = Process.get({btn, :button_props}) || %{}
    disabled = Map.get(props, :disabled, false)
    disabled_interactive = Map.get(props, :disabled_interactive, false)

    unless disabled or disabled_interactive do
      appearance = Map.get(props, :appearance, :filled)
      bg =
        case appearance do
          :filled -> {92, 6, 28}
          :tonal -> {230, 210, 215}
          _ -> {255, 255, 255}
        end

      :wxButton.setBackgroundColour(btn, bg)
      :wxButton.refresh(btn)
    end
  end

  def handle_event(_event, _btn, _props), do: :ok

  # Helper interno para recalcular textos, fontes e cores
  defp update_visual_style(btn, props) do
    appearance = Map.get(props, :appearance, :filled)
    variant = Map.get(props, :variant, :matButton)
    extended = Map.get(props, :extended, false)

    icon_before = Map.get(props, :icon_before)
    icon_after = Map.get(props, :icon_after)
    label = Map.get(props, :label, "")

    disabled = Map.get(props, :disabled, false)
    disabled_interactive = Map.get(props, :disabled_interactive, false)
    show_progress = Map.get(props, :show_progress, false)

    # 1. Define texto básico
    base_label =
      cond do
        variant in [:matIconButton, :matFab, :matMiniFab] and not extended ->
          icon_before || label || ""

        true ->
          label
      end

    # 2. Constrói rótulo final (suporta carregamento e posições de ícones)
    display_text =
      cond do
        show_progress ->
          "⏳ Carregando..."

        variant in [:matIconButton, :matFab, :matMiniFab] and not extended ->
          base_label

        true ->
          case {icon_before, base_label, icon_after} do
            {nil, lbl, nil} -> lbl
            {ib, lbl, nil} -> "#{ib} #{lbl}"
            {nil, lbl, ia} -> "#{lbl} #{ia}"
            {ib, lbl, ia} -> "#{ib} #{lbl} #{ia}"
          end
      end

    :wxButton.setLabel(btn, String.to_charlist(display_text))

    # 3. Estiliza cores
    {bg, fg} =
      cond do
        disabled ->
          {{240, 240, 240}, {160, 160, 160}}

        disabled_interactive ->
          {{224, 224, 224}, {158, 158, 158}}

        true ->
          case appearance do
            :filled -> {{92, 6, 28}, {255, 255, 255}}
            :text -> {{255, 255, 255}, {92, 6, 28}}
            :tonal -> {{230, 210, 215}, {92, 6, 28}}
            :outlined -> {{255, 255, 255}, {92, 6, 28}}
            :elevated -> {{255, 255, 255}, {92, 6, 28}}
          end
      end

    :wxButton.setBackgroundColour(btn, bg)
    :wxButton.setForegroundColour(btn, fg)

    # 4. Habilita/Desabilita fisicamente no wxWidgets
    :wxWindow.enable(btn, [enable: not disabled])

    # 5. Define tamanho da fonte
    font_size =
      case variant do
        :matFab -> 16
        :matMiniFab -> 12
        _ -> 11
      end

    font = :wxFont.new(font_size, 74, 90, 92) # SWISS normal bold
    :wxButton.setFont(btn, font)
    :wxFont.destroy(font)

    :wxWindow.refresh(btn)
  end
end
