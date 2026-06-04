defmodule WxMaterial.Components.BottomSheet do
  @moduledoc """
  Serviço e Componente Bottom Sheet (Material Design).
  Abre um painel flutuante a partir da parte inferior da janela.
  """
  import Bitwise

  @wxFRAME_NO_TASKBAR 32768
  @wxFRAME_FLOAT_ON_PARENT 8192
  @wxBORDER_SIMPLE 33554432
  @wxK_ESCAPE 27
  @wxVERTICAL 8
  @wxEXPAND 8192
  @wxALL 240

  defmodule Ref do
    @moduledoc "Referência para um Bottom Sheet aberto."
    defstruct [:frame, :parent_frame, :previous_focus, :on_dismiss]
  end

  # Abre o Bottom Sheet
  def open(parent_frame, component_node, config \\ []) do
    aria_label = Keyword.get(config, :aria_label, "Bottom Sheet")
    data = Keyword.get(config, :data, nil)
    disable_close = Keyword.get(config, :disable_close, false)
    height = Keyword.get(config, :height, 220)

    # 1. Encontra e salva o componente atualmente focado
    previous_focus = :wxWindow.findFocus()

    # 2. Calcula posição baseada no parent_frame
    {px, py} = :wxWindow.getScreenPosition(parent_frame)
    {pw, ph} = :wxWindow.getSize(parent_frame)
    x = px
    y = py + ph - height

    # 3. Cria a janela do Bottom Sheet
    frame = :wxFrame.new(parent_frame, -1, String.to_charlist(aria_label),
      pos: {x, y},
      size: {pw, height},
      style: @wxFRAME_NO_TASKBAR ||| @wxFRAME_FLOAT_ON_PARENT ||| @wxBORDER_SIMPLE
    )

    # Cor de fundo padrão (branco para contraste com o tema)
    :wxWindow.setBackgroundColour(frame, {255, 255, 255})

    # Desativa o frame pai para torná-lo modal
    :wxWindow.disable(parent_frame)

    # 4. Configura o dicionário de processo com o MAT_BOTTOM_SHEET_DATA
    # de forma que o componente que está sendo carregado possa ler!
    Process.put(:mat_bottom_sheet_data, data)

    # 5. Monta a árvore VDOM no frame
    main_sizer = :wxBoxSizer.new(@wxVERTICAL)
    :wxWindow.setSizer(frame, main_sizer)

    # Registra o Ref no dicionário para que o dismiss possa ser chamado de dentro da view
    ref = %Ref{
      frame: frame,
      parent_frame: parent_frame,
      previous_focus: previous_focus,
      on_dismiss: Keyword.get(config, :on_dismiss)
    }
    Process.put(:mat_bottom_sheet_ref, ref)

    # Monta a árvore
    root_widget = WxMaterial.UI.mount(component_node, parent: frame)
    :wxSizer.add(main_sizer, root_widget, proportion: 1, flag: @wxEXPAND ||| @wxALL, border: 15)

    :wxWindow.layout(frame)
    :wxFrame.show(frame)

    # Configura tecla Escape para fechar
    unless disable_close do
      :wxFrame.connect(frame, :char_hook)
      WxMaterial.UI.register_event(frame, "char_hook", fn _widget, raw_event ->
        {:wx, _id, _obj, _data, {:wxKey, :char_hook, key_code, _x, _y, _control_down, _shift_down, _alt_down, _meta_down, _uni_char, _raw_code, _raw_flags}} = raw_event
        if key_code == @wxK_ESCAPE do
          dismiss(ref)
        end
      end)
    end

    ref
  end

  # Recupera os dados injetados dentro do componente
  def get_data do
    Process.get(:mat_bottom_sheet_data)
  end

  # Fecha o Bottom Sheet
  def dismiss(ref, result \\ nil) do
    if ref && :wxWindow.isShown(ref.frame) do
      # 1. Habilita o frame pai novamente
      :wxWindow.enable(ref.parent_frame)

      # 2. Restaura o foco anterior
      if ref.previous_focus && :wxWindow.isShown(ref.previous_focus) do
        :wxWindow.setFocus(ref.previous_focus)
      end

      # 3. Destrói o frame
      :wxWindow.destroy(ref.frame)

      # 4. Limpa chaves do processo
      Process.delete(:mat_bottom_sheet_data)
      Process.delete(:mat_bottom_sheet_ref)

      # 5. Dispara callback de encerramento
      if is_function(ref.on_dismiss, 1) do
        ref.on_dismiss.(result)
      end
    end
    :ok
  end

  # Helper para fechar o Bottom Sheet ativo do processo corrente
  def dismiss_current(result \\ nil) do
    ref = Process.get(:mat_bottom_sheet_ref)
    dismiss(ref, result)
  end
end
