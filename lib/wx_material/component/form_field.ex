defmodule WxMaterial.Components.FormField do
  @moduledoc """
  Contêiner para campos de formulário (Material Design Form Field).
  Suporta aparência fill/outline, labels flutuantes, dicas, erros, prefixos e sufixos.
  """
  alias WxMaterial.Node
  import Bitwise

  @wxVERTICAL 8
  @wxHORIZONTAL 4
  @wxEXPAND 8192
  @wxALL 240
  @wxALIGN_CENTER_VERTICAL 256

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  def render(parent, props, mount_children_fn) do
    # Cria o painel do FormField
    panel = :wxPanel.new(parent)
    :wxWindow.setBackgroundColour(panel, {255, 255, 255})

    # Renderiza os filhos inicialmente vinculados ao painel principal
    children_widgets = mount_children_fn.(panel)

    events = Process.get(:wx_material_events) || %{}

    # Identifica os componentes filhos pelo módulo registrado no VDOM
    {label_widget, prefix_widget, suffix_widget, hint_widget, error_widget, control_widget} =
      Enum.reduce(children_widgets, {nil, nil, nil, nil, nil, nil}, fn {widget, _p}, {l, pr, su, hi, er, co} ->
        module = Map.get(events, {widget, :__module__})
        case module do
          WxMaterial.Components.FormFieldLabel -> {widget, pr, su, hi, er, co}
          WxMaterial.Components.FormFieldPrefix -> {l, widget, su, hi, er, co}
          WxMaterial.Components.FormFieldSuffix -> {l, pr, widget, hi, er, co}
          WxMaterial.Components.FormFieldHint -> {l, pr, su, widget, er, co}
          WxMaterial.Components.FormFieldError -> {l, pr, su, hi, widget, co}
          _ -> {l, pr, su, hi, er, widget}
        end
      end)

    # Define aparência (:fill ou :outline)
    appearance = Map.get(props, :appearance, :fill)

    # Painel interno de controle (que agrupa prefixo, input e sufixo)
    container_panel =
      if appearance == :outline do
        :wxPanel.new(panel, style: 2097152) # wxBORDER_SIMPLE
      else
        :wxPanel.new(panel)
      end

    bg_color = if appearance == :outline, do: {255, 255, 255}, else: {245, 245, 245}
    :wxWindow.setBackgroundColour(container_panel, bg_color)
    :wxWindow.setMinSize(container_panel, {-1, 40})

    # Reparenta os componentes do input para dentro do container_panel
    if prefix_widget, do: :wxWindow.reparent(prefix_widget, container_panel)
    if control_widget, do: :wxWindow.reparent(control_widget, container_panel)
    if suffix_widget, do: :wxWindow.reparent(suffix_widget, container_panel)

    # Cria sizer horizontal do container_panel
    container_sizer = :wxBoxSizer.new(@wxHORIZONTAL)
    :wxWindow.setSizer(container_panel, container_sizer)

    # Padding interno esquerdo
    :wxSizer.add(container_sizer, 8, 0)

    if prefix_widget do
      :wxSizer.add(container_sizer, prefix_widget, proportion: 0, flag: @wxALIGN_CENTER_VERTICAL)
      :wxSizer.add(container_sizer, 6, 0)
    end

    if control_widget do
      :wxSizer.add(container_sizer, control_widget, proportion: 1, flag: @wxEXPAND ||| @wxALL, border: 4)
    end

    if suffix_widget do
      :wxSizer.add(container_sizer, 6, 0)
      :wxSizer.add(container_sizer, suffix_widget, proportion: 0, flag: @wxALIGN_CENTER_VERTICAL)
    end

    # Padding interno direito
    :wxSizer.add(container_sizer, 8, 0)

    # Cria linha de sublinhado se for fill
    underline_line =
      if appearance == :fill do
        line = :wxStaticLine.new(panel, style: 4) # wxLI_HORIZONTAL
        :wxWindow.setBackgroundColour(line, {150, 150, 150})
        line
      else
        nil
      end

    # Inicializa visibilidade inicial de dicas e erros
    if error_widget, do: :wxWindow.show(error_widget, show: false)
    if hint_widget, do: :wxWindow.show(hint_widget, show: true)

    # Sizer principal do FormField (Vertical)
    main_sizer = :wxBoxSizer.new(@wxVERTICAL)
    :wxWindow.setSizer(panel, main_sizer)

    if label_widget do
      :wxSizer.add(main_sizer, label_widget, proportion: 0, flag: @wxEXPAND ||| @wxALL, border: 2)
    end

    :wxSizer.add(main_sizer, container_panel, proportion: 0, flag: @wxEXPAND)

    if underline_line do
      :wxSizer.add(main_sizer, underline_line, proportion: 0, flag: @wxEXPAND)
    end

    # Adiciona dicas e erros no rodapé
    if hint_widget do
      :wxSizer.add(main_sizer, hint_widget, proportion: 0, flag: @wxEXPAND ||| @wxALL, border: 2)
    end

    if error_widget do
      :wxSizer.add(main_sizer, error_widget, proportion: 0, flag: @wxEXPAND ||| @wxALL, border: 2)
    end

    # Intercepta os disparos de validação de erro do widget de controle
    if control_widget do
      original_set = Map.get(events, {control_widget, :set_error})
      original_clear = Map.get(events, {control_widget, :clear_error})

      WxMaterial.UI.register_event(control_widget, :set_error, fn msg ->
        call_original_handler(original_set, control_widget, msg)

        if label_widget and not :wx.is_null(label_widget) do
          :wxWindow.setForegroundColour(label_widget, {211, 47, 47})
          :wxWindow.refresh(label_widget)
        end

        if underline_line and not :wx.is_null(underline_line) do
          :wxWindow.setBackgroundColour(underline_line, {211, 47, 47})
          :wxWindow.refresh(underline_line)
        end

        if hint_widget and not :wx.is_null(hint_widget), do: :wxWindow.show(hint_widget, show: false)
        if error_widget and not :wx.is_null(error_widget) do
          :wxStaticText.setLabel(error_widget, String.to_charlist(msg))
          :wxWindow.show(error_widget, show: true)
        end

        layout_parent_tree(panel)
      end)

      WxMaterial.UI.register_event(control_widget, :clear_error, fn ->
        call_original_handler(original_clear, control_widget)

        if label_widget and not :wx.is_null(label_widget) do
          :wxWindow.setForegroundColour(label_widget, {117, 117, 117})
          :wxWindow.refresh(label_widget)
        end

        if underline_line and not :wx.is_null(underline_line) do
          :wxWindow.setBackgroundColour(underline_line, {150, 150, 150})
          :wxWindow.refresh(underline_line)
        end

        if error_widget and not :wx.is_null(error_widget), do: :wxWindow.show(error_widget, show: false)
        if hint_widget and not :wx.is_null(hint_widget), do: :wxWindow.show(hint_widget, show: true)

        layout_parent_tree(panel)
      end)
    end

    :wxWindow.layout(panel)
    panel
  end

  defp call_original_handler(handler, widget, msg \\ nil) do
    case handler do
      fun when is_function(fun, 0) -> fun.()
      fun when is_function(fun, 1) -> fun.(msg)
      fun when is_function(fun, 2) -> fun.(widget, msg)
      {mod, fun_name, extra_args} ->
        args = if is_nil(msg), do: [widget | extra_args], else: [widget, msg | extra_args]
        apply(mod, fun_name, args)
      _ -> :ok
    end
  end

  defp layout_parent_tree(window) do
    parent = :wxWindow.getParent(window)
    if not :wx.is_null(parent) do
      :wxWindow.layout(parent)
      layout_parent_tree(parent)
    else
      :wxWindow.layout(window)
    end
  end
end

defmodule WxMaterial.Components.FormFieldLabel do
  @moduledoc "Rótulo descritivo do FormField."
  alias WxMaterial.Node

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  def render(parent, props, _mount_children_fn) do
    content = Map.get(props, :content, "")
    required = Map.get(props, :required, false)
    label_text = if required, do: content <> " *", else: content

    label = :wxStaticText.new(parent, -1, String.to_charlist(label_text))
    font = :wxFont.new(10, 74, 90, 92) # Swiss, Normal, Bold
    :wxWindow.setFont(label, font)
    :wxWindow.setForegroundColour(label, {117, 117, 117})
    label
  end
end

defmodule WxMaterial.Components.FormFieldHint do
  @moduledoc "Texto de ajuda/dica de preenchimento."
  alias WxMaterial.Node

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  def render(parent, props, _mount_children_fn) do
    content = Map.get(props, :content, "")
    label = :wxStaticText.new(parent, -1, String.to_charlist(content))
    font = :wxFont.new(9, 74, 90, 90) # Swiss, Normal, Regular
    :wxWindow.setFont(label, font)
    :wxWindow.setForegroundColour(label, {117, 117, 117})
    label
  end
end

defmodule WxMaterial.Components.FormFieldError do
  @moduledoc "Mensagem de erro de validação."
  alias WxMaterial.Node

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  def render(parent, props, _mount_children_fn) do
    content = Map.get(props, :content, "")
    label = :wxStaticText.new(parent, -1, String.to_charlist(content))
    font = :wxFont.new(9, 74, 90, 90) # Swiss, Normal, Regular
    :wxWindow.setFont(label, font)
    :wxWindow.setForegroundColour(label, {211, 47, 47}) # Vermelho Material
    label
  end
end

defmodule WxMaterial.Components.FormFieldPrefix do
  @moduledoc "Prefixo posicionado no início do campo (ex. R$)."
  alias WxMaterial.Node

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  def render(parent, props, _mount_children_fn) do
    content = Map.get(props, :content, "")
    label = :wxStaticText.new(parent, -1, String.to_charlist(content))
    font = :wxFont.new(10, 74, 90, 90) # Swiss, Normal
    :wxWindow.setFont(label, font)
    :wxWindow.setForegroundColour(label, {117, 117, 117})
    label
  end
end

defmodule WxMaterial.Components.FormFieldSuffix do
  @moduledoc "Sufixo posicionado no fim do campo (ex. % ou .00)."
  alias WxMaterial.Node

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  def render(parent, props, _mount_children_fn) do
    content = Map.get(props, :content, "")
    label = :wxStaticText.new(parent, -1, String.to_charlist(content))
    font = :wxFont.new(10, 74, 90, 90) # Swiss, Normal
    :wxWindow.setFont(label, font)
    :wxWindow.setForegroundColour(label, {117, 117, 117})
    label
  end
end
