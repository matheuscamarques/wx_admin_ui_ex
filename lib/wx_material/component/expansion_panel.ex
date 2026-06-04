defmodule WxMaterial.Components.Accordion do
  @moduledoc """
  Contêiner acordeão que agrupa múltiplos painéis de expansão.
  Se multi=false (padrão), apenas um painel pode estar aberto por vez.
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
    panel = :wxPanel.new(parent)
    :wxWindow.setBackgroundColour(panel, {250, 250, 250}) # Cinza claro para destacar os painéis brancos

    # Define o contexto do acordeão atual para os painéis filhos se registrarem
    Process.put(:current_accordion, panel)
    Process.put({panel, :panels}, [])
    Process.put({panel, :accordion_props}, props)

    children_widgets = mount_children_fn.(panel)

    Process.delete(:current_accordion)

    sizer = :wxBoxSizer.new(@wxVERTICAL)
    :wxWindow.setSizer(panel, sizer)

    Enum.each(children_widgets, fn {child_widget, child_props} ->
      proportion = Map.get(child_props, :proportion, 0)
      flag = Map.get(child_props, :flag, @wxEXPAND ||| @wxALL)
      border = Map.get(child_props, :border, 4)
      :wxSizer.add(sizer, child_widget, proportion: proportion, flag: flag, border: border)
    end)

    :wxWindow.layout(panel)
    panel
  end
end

defmodule WxMaterial.Components.ExpansionPanel do
  @moduledoc """
  Painel expansível individual (Material Design Expansion Panel).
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
    # Cria o painel com borda simples
    panel = :wxPanel.new(parent, style: 2097152) # wxBORDER_SIMPLE
    :wxWindow.setBackgroundColour(panel, {255, 255, 255})

    # Inicializa o estado do painel no Process dictionary
    initial_expanded = Map.get(props, :expanded, false)
    disabled = Map.get(props, :disabled, false)

    Process.put({panel, :expansion_panel_state}, %{
      expanded: initial_expanded,
      disabled: disabled,
      body_widgets: [],
      action_row_widget: nil,
      toggle_btn: nil,
      parent_accordion: Process.get(:current_accordion),
      props: props
    })

    # Registra no acordeão pai se existir
    if acc_ref = Process.get(:current_accordion) do
      panels = Process.get({acc_ref, :panels}) || []
      Process.put({acc_ref, :panels}, [panel | panels])
    end

    # Renderiza os filhos
    children_widgets = mount_children_fn.(panel)

    events = Process.get(:wx_material_events) || %{}

    # Agrupa os filhos baseados no tipo do componente
    {header_widget, action_row_widget, body_widgets} =
      Enum.reduce(children_widgets, {nil, nil, []}, fn {widget, p}, {h, a, b} ->
        module = Map.get(events, {widget, :__module__})
        case module do
          WxMaterial.Components.ExpansionPanelHeader -> {widget, a, b}
          WxMaterial.Components.ActionRow -> {h, widget, b}
          _ -> {h, a, [{widget, p} | b]}
        end
      end)
    body_widgets = Enum.reverse(body_widgets)

    # Recupera o estado atualizado (que pode ter o toggle_btn adicionado pelo Header)
    state = Process.get({panel, :expansion_panel_state})
    state = %{state | body_widgets: body_widgets, action_row_widget: action_row_widget}
    Process.put({panel, :expansion_panel_state}, state)

    # Aplica visibilidade inicial das partes expansíveis
    set_panel_expanded(panel, state, initial_expanded)

    # Cria sizer vertical do painel
    sizer = :wxBoxSizer.new(@wxVERTICAL)
    :wxWindow.setSizer(panel, sizer)

    if header_widget do
      :wxSizer.add(sizer, header_widget, proportion: 0, flag: @wxEXPAND)
    end

    # Adiciona os filhos do corpo
    Enum.each(body_widgets, fn {w, _} ->
      :wxSizer.add(sizer, w, proportion: 0, flag: @wxEXPAND ||| @wxALL, border: 12)
    end)

    if action_row_widget do
      # Adiciona uma linha divisória discreta acima das ações
      line = :wxStaticLine.new(panel, style: 4) # wxLI_HORIZONTAL
      :wxWindow.setBackgroundColour(line, {240, 240, 240})
      :wxSizer.add(sizer, line, proportion: 0, flag: @wxEXPAND)
      :wxSizer.add(sizer, action_row_widget, proportion: 0, flag: @wxEXPAND)
    end

    :wxWindow.layout(panel)
    panel
  end

  # Alterna o estado de expansão
  def toggle_expansion(panel_widget) do
    state = Process.get({panel_widget, :expansion_panel_state})

    if state && not state.disabled do
      new_expanded = not state.expanded
      set_panel_expanded(panel_widget, state, new_expanded)

      # Se for acordeão de seleção única, recolhe os outros painéis
      if new_expanded and state.parent_accordion do
        acc_props = Process.get({state.parent_accordion, :accordion_props}) || %{}
        multi = Map.get(acc_props, :multi, false)

        if not multi do
          other_panels = Process.get({state.parent_accordion, :panels}) || []
          Enum.each(other_panels, fn other_panel ->
            if other_panel != panel_widget do
              other_state = Process.get({other_panel, :expansion_panel_state})
              if other_state && other_state.expanded do
                set_panel_expanded(other_panel, other_state, false)
              end
            end
          end)
        end
      end

      # Dispara callback se configurado nas propriedades
      if on_toggle = Map.get(state.props, :on_toggle) do
        if is_function(on_toggle, 1) do
          on_toggle.(new_expanded)
        end
      end

      layout_parent_tree(panel_widget)
    end
  end

  # Ajusta visibilidade física dos filhos do painel
  defp set_panel_expanded(panel_widget, state, expanded) do
    Enum.each(state.body_widgets, fn {w, _} ->
      :wxWindow.show(w, show: expanded)
    end)

    if state.action_row_widget do
      :wxWindow.show(state.action_row_widget, show: expanded)
    end

    # Rotaciona indicador de expansão visual
    if state.toggle_btn && not :wx.is_null(state.toggle_btn) do
      char = if expanded, do: "▲", else: "▼"
      :wxStaticText.setLabel(state.toggle_btn, String.to_charlist(char))
    end

    new_state = %{state | expanded: expanded}
    Process.put({panel_widget, :expansion_panel_state}, new_state)
  end

  # Sobe na hierarquia recalculando layouts para ajustar o restante da tela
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

defmodule WxMaterial.Components.ExpansionPanelHeader do
  @moduledoc "Cabeçalho clicável do painel de expansão."
  alias WxMaterial.Node

  @wxHORIZONTAL 4
  @wxALIGN_CENTER_VERTICAL 256

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  def render(parent, props, mount_children_fn) do
    header_panel = :wxPanel.new(parent)
    :wxWindow.setBackgroundColour(header_panel, {255, 255, 255})
    :wxWindow.setMinSize(header_panel, {-1, 48})

    sizer = :wxBoxSizer.new(@wxHORIZONTAL)
    :wxWindow.setSizer(header_panel, sizer)

    # Margem interna esquerda
    :wxSizer.add(sizer, 16, 0)

    children_widgets = mount_children_fn.(header_panel)

    # Adiciona os títulos e descrições ao sizer
    Enum.each(children_widgets, fn {child_widget, _child_props} ->
      :wxSizer.add(sizer, child_widget, proportion: 1, flag: @wxALIGN_CENTER_VERTICAL)
    end)

    # Adiciona o ícone de toggle se não for ocultado
    parent_state = Process.get({parent, :expansion_panel_state})
    hide_toggle = Map.get(props, :hide_toggle, false) or (parent_state && Map.get(parent_state.props, :hide_toggle, false))

    toggle_btn =
      if not hide_toggle do
        char = if parent_state && parent_state.expanded, do: "▲", else: "▼"
        btn = :wxStaticText.new(header_panel, -1, String.to_charlist(char))
        font = :wxFont.new(10, 74, 90, 92) # Swiss, Normal, Bold
        :wxWindow.setFont(btn, font)
        :wxWindow.setForegroundColour(btn, {117, 117, 117})
        :wxSizer.add(sizer, btn, proportion: 0, flag: @wxALIGN_CENTER_VERTICAL)
        btn
      else
        nil
      end

    # Margem interna direita
    :wxSizer.add(sizer, 16, 0)

    # Associa o toggle_btn ao estado do ExpansionPanel pai
    if parent_state do
      Process.put({parent, :expansion_panel_state}, %{parent_state | toggle_btn: toggle_btn})
    end

    # Efeito Hover premium
    :wxPanel.connect(header_panel, :enter_window)
    :wxPanel.connect(header_panel, :leave_window)

    WxMaterial.UI.register_event(header_panel, "mouse_enter", fn panel_obj, _raw_event ->
      state = Process.get({parent, :expansion_panel_state})
      unless state && state.disabled do
        :wxWindow.setBackgroundColour(panel_obj, {245, 245, 245})
        :wxWindow.refresh(panel_obj)
      end
    end)

    WxMaterial.UI.register_event(header_panel, "mouse_leave", fn panel_obj, _raw_event ->
      :wxWindow.setBackgroundColour(panel_obj, {255, 255, 255})
      :wxWindow.refresh(panel_obj)
    end)

    # Conecta eventos de clique (left_up)
    :wxPanel.connect(header_panel, :left_up)
    WxMaterial.UI.register_event(header_panel, "left_up", fn _obj, _raw_event ->
      WxMaterial.Components.ExpansionPanel.toggle_expansion(parent)
    end)

    # Redireciona cliques em qualquer filho para o painel expansor pai
    Enum.each(children_widgets, fn {child_widget, _child_props} ->
      try do
        :wxWindow.connect(child_widget, :left_up)
        WxMaterial.UI.register_event(child_widget, "left_up", fn _obj, _raw_event ->
          WxMaterial.Components.ExpansionPanel.toggle_expansion(parent)
        end)
      rescue
        _ -> :ok
      end
    end)

    if toggle_btn do
      :wxStaticText.connect(toggle_btn, :left_up)
      WxMaterial.UI.register_event(toggle_btn, "left_up", fn _obj, _raw_event ->
        WxMaterial.Components.ExpansionPanel.toggle_expansion(parent)
      end)
    end

    :wxWindow.layout(header_panel)
    header_panel
  end
end

defmodule WxMaterial.Components.PanelTitle do
  @moduledoc "Título principal do painel de expansão."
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
    font = :wxFont.new(11, 74, 90, 92) # Swiss, Normal, Bold
    :wxWindow.setFont(label, font)
    :wxWindow.setForegroundColour(label, {33, 33, 33})
    label
  end
end

defmodule WxMaterial.Components.PanelDescription do
  @moduledoc "Descrição ou resumo secundário do painel de expansão."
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
    font = :wxFont.new(10, 74, 90, 90) # Swiss, Normal, Regular
    :wxWindow.setFont(label, font)
    :wxWindow.setForegroundColour(label, {117, 117, 117})
    label
  end
end

defmodule WxMaterial.Components.ActionRow do
  @moduledoc "Linha de botões de ações ao final do painel expansível."
  alias WxMaterial.Node

  @wxHORIZONTAL 4
  @wxALL 240

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  def render(parent, props, mount_children_fn) do
    panel = :wxPanel.new(parent)
    :wxWindow.setBackgroundColour(panel, {255, 255, 255})
    :wxWindow.setMinSize(panel, {-1, 52})

    sizer = :wxBoxSizer.new(@wxHORIZONTAL)
    :wxWindow.setSizer(panel, sizer)

    # Margem interna esquerda
    :wxSizer.add(sizer, 16, 0)

    # Alinhamento dos botões (padrão: :end)
    align = Map.get(props, :align, :end)

    if align == :end or align == :center do
      :wxSizer.add(sizer, 0, 0, proportion: 1)
    end

    children_widgets = mount_children_fn.(panel)

    Enum.each(children_widgets, fn {child_widget, child_props} ->
      proportion = Map.get(child_props, :proportion, 0)
      flag = Map.get(child_props, :flag, @wxALL)
      border = Map.get(child_props, :border, 8)
      :wxSizer.add(sizer, child_widget, proportion: proportion, flag: flag, border: border)
    end)

    if align == :center do
      :wxSizer.add(sizer, 0, 0, proportion: 1)
    end

    # Margem interna direita
    :wxSizer.add(sizer, 16, 0)

    :wxWindow.layout(panel)
    panel
  end
end
