defmodule WxMaterial.UI do
  @moduledoc """
  O interpretador e motor de renderização da árvore de UI (VDOM).
  Instancia os componentes físicos no WxWidgets e gerencia a propagação de eventos.
  """
  alias WxMaterial.Node

  @doc """
  Monta a árvore de componentes a partir do nó raiz.
  Registra os eventos no processo chamador.
  """
  def mount(node = %Node{}, opts) do
    parent = Keyword.fetch!(opts, :parent)
    wx_env = Keyword.get_lazy(opts, :wx_env, fn -> :wx.get_env() end)
    :wx.set_env(wx_env)

    # Inicializa o registro de eventos no dicionário do processo chamador
    unless Process.get(:wx_material_events) do
      Process.put(:wx_material_events, %{})
    end

    render_node(node, parent)
  end

  @doc """
  Registra um tratador de eventos para um widget específico.
  """
  def register_event(widget, event_name, handler) do
    events = Process.get(:wx_material_events) || %{}
    events = Map.put(events, {widget, event_name}, handler)
    Process.put(:wx_material_events, events)
    :ok
  end

  @doc """
  Despacha os eventos do WxWidgets para os callbacks correspondentes.
  Deve ser invocado no handle_info do processo que chamou o `mount/2`.
  """
  def dispatch_event({:wx, _id, obj, _data, {:wxCommand, :command_menu_selected, item_id, _, _}} = raw_event) do
    case Process.get({obj, {:menu_item, item_id}}) do
      fun when is_function(fun, 0) -> fun.()
      fun when is_function(fun, 1) -> fun.(raw_event)
      _ -> :ok
    end
  end

  def dispatch_event({:wx, _id, obj, _data, event_tuple} = raw_event) do
    event_type = elem(event_tuple, 0)
    action = elem(event_tuple, 1)
    event_name = WxMaterial.Events.normalize(event_type, action)

    events = Process.get(:wx_material_events) || %{}

    case Map.get(events, {obj, event_name}) do
      nil ->
        # Fallback para o módulo do componente
        case Map.get(events, {obj, :__module__}) do
          nil -> :ok
          module ->
            if function_exported?(module, :handle_event, 3) do
              props = Map.get(events, {obj, :__props__}, %{})
              module.handle_event(event_name, obj, props)
            end
        end

      fun when is_function(fun, 0) ->
        fun.()

      fun when is_function(fun, 1) ->
        fun.(raw_event)

      fun when is_function(fun, 2) ->
        fun.(obj, raw_event)

      pid when is_pid(pid) ->
        send(pid, {event_name, obj, raw_event})

      {module, fun_name, extra_args} ->
        apply(module, fun_name, [obj | extra_args])
    end
  end

  def dispatch_event(_other), do: :ok

  @doc """
  Despacha notificações de validação de formulário enviadas pelo FormContext.
  """
  def dispatch_field_notification(widget, message) do
    try do
      if not :wx.is_null(widget) do
        events = Process.get(:wx_material_events) || %{}

        case message do
          :clear_error ->
            case Map.get(events, {widget, :clear_error}) do
              fun when is_function(fun, 0) -> fun.()
              {module, fun_name, extra_args} -> apply(module, fun_name, [widget | extra_args])
              nil ->
                case Map.get(events, {widget, :__module__}) do
                  nil -> :ok
                  module ->
                    if function_exported?(module, :handle_info, 2) do
                      module.handle_info(:clear_error, %{widget: widget})
                    end
                end
            end

          {:set_error, msg} ->
            case Map.get(events, {widget, :set_error}) do
              fun when is_function(fun, 1) -> fun.(msg)
              {module, fun_name, extra_args} -> apply(module, fun_name, [widget, msg | extra_args])
              nil ->
                case Map.get(events, {widget, :__module__}) do
                  nil -> :ok
                  module ->
                    if function_exported?(module, :handle_info, 2) do
                      module.handle_info({:set_error, msg}, %{widget: widget})
                    end
                end
            end
        end
      else
        :ok
      end
    rescue
      _ -> :ok
    end
  end

  # Renderiza um nó individual recursivamente
  defp render_node(%Node{module: module, props: props, children: children}, parent) do
    # Função enviada para o render/3 montar os filhos na ordem correta
    mount_children_fn = fn container_widget ->
      Enum.map(children, fn child ->
        child_widget = render_node(child, container_widget)
        {child_widget, child.props}
      end)
    end

    # Instancia o widget C++ através do módulo do componente
    widget = module.render(parent, props, mount_children_fn)

    # Registra o metadado do módulo e propriedades para fallback de eventos
    register_event(widget, :__module__, module)
    register_event(widget, :__props__, props)

    # Executa o callback de referência (ref) caso fornecido
    if ref_fun = Map.get(props, :ref) do
      if is_function(ref_fun, 1) do
        ref_fun.(widget)
      end
    end

    widget
  end
end
