defmodule WxMaterial.Components.List do
  @moduledoc """
  Contêiner básico de lista (Material Design List).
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

  def render(parent, _props, mount_children_fn) do
    list_panel = :wxPanel.new(parent)
    :wxWindow.setBackgroundColour(list_panel, {255, 255, 255})

    sizer = :wxBoxSizer.new(@wxVERTICAL)
    :wxWindow.setSizer(list_panel, sizer)

    children_widgets = mount_children_fn.(list_panel)

    Enum.each(children_widgets, fn {child_widget, child_props} ->
      proportion = Map.get(child_props, :proportion, 0)
      flag = Map.get(child_props, :flag, @wxEXPAND ||| @wxALL)
      border = Map.get(child_props, :border, 2)
      :wxSizer.add(sizer, child_widget, proportion: proportion, flag: flag, border: border)
    end)

    :wxWindow.layout(list_panel)
    list_panel
  end
end

defmodule WxMaterial.Components.NavList do
  @moduledoc "Lista para navegação de links."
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

  def render(parent, _props, mount_children_fn) do
    panel = :wxPanel.new(parent)
    :wxWindow.setBackgroundColour(panel, {255, 255, 255})

    sizer = :wxBoxSizer.new(@wxVERTICAL)
    :wxWindow.setSizer(panel, sizer)

    children_widgets = mount_children_fn.(panel)

    Enum.each(children_widgets, fn {child_widget, child_props} ->
      proportion = Map.get(child_props, :proportion, 0)
      flag = Map.get(child_props, :flag, @wxEXPAND ||| @wxALL)
      border = Map.get(child_props, :border, 2)
      :wxSizer.add(sizer, child_widget, proportion: proportion, flag: flag, border: border)
    end)

    :wxWindow.layout(panel)
    panel
  end
end

defmodule WxMaterial.Components.ActionList do
  @moduledoc "Lista onde cada item executa uma ação de clique."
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

  def render(parent, _props, mount_children_fn) do
    panel = :wxPanel.new(parent)
    :wxWindow.setBackgroundColour(panel, {255, 255, 255})

    sizer = :wxBoxSizer.new(@wxVERTICAL)
    :wxWindow.setSizer(panel, sizer)

    children_widgets = mount_children_fn.(panel)

    Enum.each(children_widgets, fn {child_widget, child_props} ->
      proportion = Map.get(child_props, :proportion, 0)
      flag = Map.get(child_props, :flag, @wxEXPAND ||| @wxALL)
      border = Map.get(child_props, :border, 2)
      :wxSizer.add(sizer, child_widget, proportion: proportion, flag: flag, border: border)
    end)

    :wxWindow.layout(panel)
    panel
  end
end

defmodule WxMaterial.Components.SelectionList do
  @moduledoc "Lista de seleção única ou múltipla de valores."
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
    :wxWindow.setBackgroundColour(panel, {255, 255, 255})

    # Registra o contexto de seleção
    Process.put(:current_selection_list, panel)
    Process.put({panel, :selection_list_state}, %{
      multiple: Map.get(props, :multiple, false),
      selected_values: Map.get(props, :selected_values, []),
      options: [],
      props: props
    })

    children_widgets = mount_children_fn.(panel)

    Process.delete(:current_selection_list)

    sizer = :wxBoxSizer.new(@wxVERTICAL)
    :wxWindow.setSizer(panel, sizer)

    Enum.each(children_widgets, fn {child_widget, child_props} ->
      proportion = Map.get(child_props, :proportion, 0)
      flag = Map.get(child_props, :flag, @wxEXPAND ||| @wxALL)
      border = Map.get(child_props, :border, 2)
      :wxSizer.add(sizer, child_widget, proportion: proportion, flag: flag, border: border)
    end)

    :wxWindow.layout(panel)
    panel
  end

  # Alterna seleção do item
  def toggle_option(list_widget, _option_widget, value) do
    state = Process.get({list_widget, :selection_list_state})

    if state do
      selected_values = state.selected_values
      multiple = state.multiple

      new_selected =
        if multiple do
          if value in selected_values do
            List.delete(selected_values, value)
          else
            [value | selected_values]
          end
        else
          [value]
        end

      # Atualiza o estado
      new_state = %{state | selected_values: new_selected}
      Process.put({list_widget, :selection_list_state}, new_state)

      # Atualiza visualmente todas as opções pertencentes a esta lista
      Enum.each(state.options, fn opt ->
        opt_val = Process.get({opt, :option_value})
        is_selected = opt_val in new_selected
        update_option_visual(opt, is_selected)
      end)

      # Dispara callback se configurado
      if on_selection_change = Map.get(state.props, :on_selection_change) do
        if is_function(on_selection_change, 1) do
          on_selection_change.(new_selected)
        end
      end
    end
  end

  defp update_option_visual(opt_widget, is_selected) do
    bg = if is_selected, do: {230, 242, 250}, else: {255, 255, 255}
    :wxWindow.setBackgroundColour(opt_widget, bg)
    
    # Atualiza também o container de texto interno se existir
    if text_cont = Process.get({opt_widget, :text_container_ref}) do
      :wxWindow.setBackgroundColour(text_cont, bg)
      :wxWindow.refresh(text_cont)
    end
    
    # Se houver um ícone/indicador de marcação (ex. checkbox de seleção)
    if indicator = Process.get({opt_widget, :indicator_ref}) do
      char = if is_selected, do: "☑", else: "☐"
      :wxStaticText.setLabel(indicator, String.to_charlist(char))
    end
    
    :wxWindow.refresh(opt_widget)
  end
end

defmodule WxMaterial.Components.ListItem do
  @moduledoc "Item de lista padrão."
  alias WxMaterial.Node
  import Bitwise

  @wxHORIZONTAL 4
  @wxVERTICAL 8
  @wxEXPAND 8192
  @wxALIGN_CENTER_VERTICAL 256

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  def render(parent, props, mount_children_fn) do
    item_panel = :wxPanel.new(parent)
    :wxWindow.setBackgroundColour(item_panel, {255, 255, 255})
    :wxWindow.setMinSize(item_panel, {-1, 44})

    children_widgets = mount_children_fn.(item_panel)

    events = Process.get(:wx_material_events) || %{}

    # Identifica componentes filhos
    {avatar_widget, icon_widget, title_widget, line_widgets, meta_widget} =
      Enum.reduce(children_widgets, {nil, nil, nil, [], nil}, fn {widget, p}, {av, ic, ti, li, me} ->
        module = Map.get(events, {widget, :__module__})
        case module do
          WxMaterial.Components.ListItemAvatar -> {widget, ic, ti, li, me}
          WxMaterial.Components.ListItemIcon -> {av, widget, ti, li, me}
          WxMaterial.Components.ListItemTitle -> {av, ic, widget, li, me}
          WxMaterial.Components.ListItemLine -> {av, ic, ti, [{widget, p} | li], me}
          WxMaterial.Components.ListItemMeta -> {av, ic, ti, li, widget}
          _ -> {av, ic, ti, li, widget}
        end
      end)
    line_widgets = Enum.reverse(line_widgets)

    sizer = :wxBoxSizer.new(@wxHORIZONTAL)
    :wxWindow.setSizer(item_panel, sizer)

    :wxSizer.add(sizer, 16, 0)

    # Ícone ou Avatar
    if avatar_widget do
      :wxSizer.add(sizer, avatar_widget, proportion: 0, flag: @wxALIGN_CENTER_VERTICAL)
      :wxSizer.add(sizer, 16, 0)
    else
      if icon_widget do
        :wxSizer.add(sizer, icon_widget, proportion: 0, flag: @wxALIGN_CENTER_VERTICAL)
        :wxSizer.add(sizer, 16, 0)
      end
    end

    # Título e linhas empilhadas verticalmente
    text_container = :wxPanel.new(item_panel)
    :wxWindow.setBackgroundColour(text_container, {255, 255, 255})
    text_sizer = :wxBoxSizer.new(@wxVERTICAL)
    :wxWindow.setSizer(text_container, text_sizer)

    if title_widget do
      :wxWindow.reparent(title_widget, text_container)
      :wxSizer.add(text_sizer, title_widget, proportion: 0, flag: @wxEXPAND)
    end

    Enum.each(line_widgets, fn {w, _} ->
      :wxWindow.reparent(w, text_container)
      :wxSizer.add(text_sizer, w, proportion: 0, flag: @wxEXPAND)
    end)

    :wxWindow.layout(text_container)
    :wxSizer.add(sizer, text_container, proportion: 1, flag: @wxALIGN_CENTER_VERTICAL)

    if meta_widget do
      :wxSizer.add(sizer, 16, 0)
      :wxSizer.add(sizer, meta_widget, proportion: 0, flag: @wxALIGN_CENTER_VERTICAL)
    end

    :wxSizer.add(sizer, 16, 0)

    # Configura o hover
    :wxPanel.connect(item_panel, :enter_window)
    :wxPanel.connect(item_panel, :leave_window)

    WxMaterial.UI.register_event(item_panel, "mouse_enter", fn panel_obj, _raw_event ->
      :wxWindow.setBackgroundColour(panel_obj, {245, 245, 245})
      :wxWindow.setBackgroundColour(text_container, {245, 245, 245})
      :wxWindow.refresh(panel_obj)
      :wxWindow.refresh(text_container)
    end)

    WxMaterial.UI.register_event(item_panel, "mouse_leave", fn panel_obj, _raw_event ->
      :wxWindow.setBackgroundColour(panel_obj, {255, 255, 255})
      :wxWindow.setBackgroundColour(text_container, {255, 255, 255})
      :wxWindow.refresh(panel_obj)
      :wxWindow.refresh(text_container)
    end)

    # Clique de Ação/Navegação
    if on_click = Map.get(props, :on_click) do
      :wxPanel.connect(item_panel, :left_up)
      WxMaterial.UI.register_event(item_panel, "left_up", fn _obj, _raw_event ->
        on_click.()
      end)

      # Registra clique nos filhos também
      Enum.each(children_widgets, fn {w, _} ->
        try do
          :wxWindow.connect(w, :left_up)
          WxMaterial.UI.register_event(w, "left_up", fn _obj, _raw_event ->
            on_click.()
          end)
        rescue
          _ -> :ok
        end
      end)
    end

    :wxWindow.layout(item_panel)
    item_panel
  end
end

defmodule WxMaterial.Components.ListOption do
  @moduledoc "Item selecionável dentro de uma SelectionList."
  alias WxMaterial.Node

  @wxHORIZONTAL 4
  @wxVERTICAL 8
  @wxEXPAND 8192
  @wxALIGN_CENTER_VERTICAL 256

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  def render(parent, props, mount_children_fn) do
    option_panel = :wxPanel.new(parent)
    :wxWindow.setBackgroundColour(option_panel, {255, 255, 255})
    :wxWindow.setMinSize(option_panel, {-1, 44})

    value = Map.get(props, :value)
    parent_list = Process.get(:current_selection_list)

    # Registra-se no acordeão pai
    if parent_list do
      state = Process.get({parent_list, :selection_list_state})
      if state do
        Process.put({parent_list, :selection_list_state}, %{state | options: [option_panel | state.options]})
      end
    end

    children_widgets = mount_children_fn.(option_panel)

    events = Process.get(:wx_material_events) || %{}

    {avatar_widget, icon_widget, title_widget, line_widgets, meta_widget} =
      Enum.reduce(children_widgets, {nil, nil, nil, [], nil}, fn {widget, p}, {av, ic, ti, li, me} ->
        module = Map.get(events, {widget, :__module__})
        case module do
          WxMaterial.Components.ListItemAvatar -> {widget, ic, ti, li, me}
          WxMaterial.Components.ListItemIcon -> {av, widget, ti, li, me}
          WxMaterial.Components.ListItemTitle -> {av, ic, widget, li, me}
          WxMaterial.Components.ListItemLine -> {av, ic, ti, [{widget, p} | li], me}
          WxMaterial.Components.ListItemMeta -> {av, ic, ti, li, widget}
          _ -> {av, ic, ti, li, widget}
        end
      end)
    line_widgets = Enum.reverse(line_widgets)

    # Determina se está inicialmente selecionado
    is_initially_selected =
      if parent_list do
        state = Process.get({parent_list, :selection_list_state})
        state && value in state.selected_values
      else
        false
      end

    # Cria o indicador visual (checkbox/rádio emoji)
    indicator_char = if is_initially_selected, do: "☑", else: "☐"
    indicator = :wxStaticText.new(option_panel, -1, String.to_charlist(indicator_char))
    font_ind = :wxFont.new(12, 74, 90, 90)
    :wxWindow.setFont(indicator, font_ind)
    :wxWindow.setForegroundColour(indicator, {33, 150, 243}) # Azul

    sizer = :wxBoxSizer.new(@wxHORIZONTAL)
    :wxWindow.setSizer(option_panel, sizer)

    :wxSizer.add(sizer, 16, 0)
    :wxSizer.add(sizer, indicator, proportion: 0, flag: @wxALIGN_CENTER_VERTICAL)
    :wxSizer.add(sizer, 12, 0)

    # Ícone ou Avatar
    if avatar_widget do
      :wxSizer.add(sizer, avatar_widget, proportion: 0, flag: @wxALIGN_CENTER_VERTICAL)
      :wxSizer.add(sizer, 16, 0)
    else
      if icon_widget do
        :wxSizer.add(sizer, icon_widget, proportion: 0, flag: @wxALIGN_CENTER_VERTICAL)
        :wxSizer.add(sizer, 16, 0)
      end
    end

    text_container = :wxPanel.new(option_panel)
    :wxWindow.setBackgroundColour(text_container, {255, 255, 255})
    text_sizer = :wxBoxSizer.new(@wxVERTICAL)
    :wxWindow.setSizer(text_container, text_sizer)

    if title_widget do
      :wxWindow.reparent(title_widget, text_container)
      :wxSizer.add(text_sizer, title_widget, proportion: 0, flag: @wxEXPAND)
    end

    Enum.each(line_widgets, fn {w, _} ->
      :wxWindow.reparent(w, text_container)
      :wxSizer.add(text_sizer, w, proportion: 0, flag: @wxEXPAND)
    end)

    :wxWindow.layout(text_container)
    :wxSizer.add(sizer, text_container, proportion: 1, flag: @wxALIGN_CENTER_VERTICAL)

    if meta_widget do
      :wxSizer.add(sizer, 16, 0)
      :wxSizer.add(sizer, meta_widget, proportion: 0, flag: @wxALIGN_CENTER_VERTICAL)
    end

    :wxSizer.add(sizer, 16, 0)

    # Salva referências no dicionário do painel para atualizações visuais
    Process.put({option_panel, :text_container_ref}, text_container)
    Process.put({option_panel, :indicator_ref}, indicator)
    Process.put({option_panel, :option_value}, value)

    # Aplica cor inicial
    init_bg = if is_initially_selected, do: {230, 242, 250}, else: {255, 255, 255}
    :wxWindow.setBackgroundColour(option_panel, init_bg)
    :wxWindow.setBackgroundColour(text_container, init_bg)

    # Hover
    :wxPanel.connect(option_panel, :enter_window)
    :wxPanel.connect(option_panel, :leave_window)

    WxMaterial.UI.register_event(option_panel, "mouse_enter", fn panel_obj, _raw_event ->
      opt_val = Process.get({panel_obj, :option_value})
      is_selected =
        if parent_list do
          st = Process.get({parent_list, :selection_list_state})
          st && opt_val in st.selected_values
        else
          false
        end
      bg = if is_selected, do: {215, 235, 245}, else: {245, 245, 245}
      :wxWindow.setBackgroundColour(panel_obj, bg)
      :wxWindow.setBackgroundColour(text_container, bg)
      :wxWindow.refresh(panel_obj)
      :wxWindow.refresh(text_container)
    end)

    WxMaterial.UI.register_event(option_panel, "mouse_leave", fn panel_obj, _raw_event ->
      opt_val = Process.get({panel_obj, :option_value})
      is_selected =
        if parent_list do
          st = Process.get({parent_list, :selection_list_state})
          st && opt_val in st.selected_values
        else
          false
        end
      bg = if is_selected, do: {230, 242, 250}, else: {255, 255, 255}
      :wxWindow.setBackgroundColour(panel_obj, bg)
      :wxWindow.setBackgroundColour(text_container, bg)
      :wxWindow.refresh(panel_obj)
      :wxWindow.refresh(text_container)
    end)

    # Clique de seleção
    :wxPanel.connect(option_panel, :left_up)
    WxMaterial.UI.register_event(option_panel, "left_up", fn _obj, _raw_event ->
      if parent_list do
        WxMaterial.Components.SelectionList.toggle_option(parent_list, option_panel, value)
      end
    end)

    Enum.each(children_widgets, fn {w, _} ->
      try do
        :wxWindow.connect(w, :left_up)
        WxMaterial.UI.register_event(w, "left_up", fn _obj, _raw_event ->
          if parent_list do
            WxMaterial.Components.SelectionList.toggle_option(parent_list, option_panel, value)
          end
        end)
      rescue
        _ -> :ok
      end
    end)

    :wxWindow.layout(option_panel)
    option_panel
  end
end

defmodule WxMaterial.Components.ListItemTitle do
  @moduledoc "Título principal do item de lista."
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

defmodule WxMaterial.Components.ListItemLine do
  @moduledoc "Linha secundária do item de lista."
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

defmodule WxMaterial.Components.ListItemMeta do
  @moduledoc "Elemento posicionado à direita do item de lista."
  alias WxMaterial.Node

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  def render(parent, _props, mount_children_fn) do
    # Retorna o primeiro filho montado para simplificar, ou monta um painel
    children_widgets = mount_children_fn.(parent)
    case children_widgets do
      [{w, _} | _] -> w
      _ -> :wxPanel.new(parent)
    end
  end
end

defmodule WxMaterial.Components.ListItemAvatar do
  @moduledoc "Avatar posicionado à esquerda do item de lista."
  alias WxMaterial.Node

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  def render(parent, props, _mount_children_fn) do
    # No desktop, desenha o avatar como um texto com emoji de rosto/foto ou iniciais estilizadas
    content = Map.get(props, :content, "👤")
    label = :wxStaticText.new(parent, -1, String.to_charlist(content))
    font = :wxFont.new(16, 74, 90, 90)
    :wxWindow.setFont(label, font)
    label
  end
end

defmodule WxMaterial.Components.ListItemIcon do
  @moduledoc "Ícone posicionado à esquerda do item de lista."
  alias WxMaterial.Node

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  def render(parent, _props, mount_children_fn) do
    # Delega para a renderização normal dos filhos
    children_widgets = mount_children_fn.(parent)
    case children_widgets do
      [{w, _} | _] -> w
      _ -> :wxPanel.new(parent)
    end
  end
end
