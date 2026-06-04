defmodule WxMaterial.Components.Menu do
  @moduledoc """
  Contêiner declarativo para Menus flutuantes (Material Design Menu).
  """
  alias WxMaterial.Node

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  # O Menu em si é declarativo e não renderiza nada na sizer tree principal.
  def render(_parent, _props, _mount_children_fn) do
    nil
  end
end

defmodule WxMaterial.Components.MenuItem do
  @moduledoc "Item individual do Menu."
  alias WxMaterial.Node

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  def render(_parent, _props, _mount_children_fn) do
    nil
  end
end

defmodule WxMaterial.Components.MenuSeparator do
  @moduledoc "Divisor horizontal dentro do Menu."
  alias WxMaterial.Node

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  def render(_parent, _props, _mount_children_fn) do
    nil
  end
end

defmodule WxMaterial.Components.MenuTrigger do
  @moduledoc """
  Botão ou widget gatilho que abre o Menu ao ser clicado (matMenuTriggerFor).
  """
  alias WxMaterial.Node

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  def render(parent, props, mount_children_fn) do
    children_widgets = mount_children_fn.(parent)

    case children_widgets do
      [{btn_widget, _} | _] ->
        menu_node = Map.get(props, :menu)

        if menu_node do
          # Conecta evento de clique do widget gatilho para disparar o Menu
          WxMaterial.UI.register_event(btn_widget, "click", fn ->
            open_menu(parent, btn_widget, menu_node)
          end)
        end

        btn_widget

      _ ->
        :wxPanel.new(parent)
    end
  end

  defp open_menu(parent_window, trigger_widget, menu_node) do
    menu = :wxMenu.new()

    # O frame/janela contêiner deve estar conectado para escutar as seleções do menu
    :wxWindow.connect(parent_window, :command_menu_selected)

    build_menu_items(parent_window, menu, menu_node.children, 1000)

    # Abre o menu flutuante em relação ao gatilho
    :wxWindow.popupMenu(trigger_widget, menu)

    # Destrói após o fechamento para liberar recursos
    :wxMenu.destroy(menu)
  end

  defp build_menu_items(_parent, _menu, [], _start_id), do: :ok

  defp build_menu_items(parent_window, menu, [item_node | rest], current_id) do
    label = Map.get(item_node.props, :label, "Item")
    disabled = Map.get(item_node.props, :disabled, false)
    on_click = Map.get(item_node.props, :on_click)

    cond do
      item_node.module == WxMaterial.Components.MenuSeparator or label == :separator or label == "-" ->
        :wxMenu.appendSeparator(menu)
        build_menu_items(parent_window, menu, rest, current_id)

      not Enum.empty?(item_node.children) ->
        # Se possuir filhos, instancia como um Sub-menu
        submenu = :wxMenu.new()
        build_menu_items(parent_window, submenu, item_node.children, current_id + 100)
        
        :wxMenu.append(menu, current_id, String.to_charlist(label), submenu)
        build_menu_items(parent_window, menu, rest, current_id + 1)

      true ->
        # Item de menu simples
        menu_item = :wxMenu.append(menu, current_id, String.to_charlist(label))

        if disabled do
          :wxMenuItem.enable(menu_item, [enable: false])
        end

        if on_click do
          Process.put({parent_window, {:menu_item, current_id}}, on_click)
        end

        build_menu_items(parent_window, menu, rest, current_id + 1)
    end
  end
end
