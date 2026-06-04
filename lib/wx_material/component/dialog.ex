defmodule WxMaterial.Components.Dialog do
  @moduledoc """
  Serviço e contêiner para caixas de diálogo modais (Material Design Dialog).
  Usa concorrência isolada para não bloquear o loop de eventos principal da aplicação.
  """
  alias WxMaterial.Node
  import Bitwise

  @wxVERTICAL 8
  @wxEXPAND 8192
  @wxALL 240

  # WxMaterial.Components.Dialog.open(parent, title, content_node, options)
  def open(parent, title, content_node = %Node{}, opts \\ []) do
    caller_pid = self()
    wx_env = :wx.get_env()

    # Desabilita temporariamente o controle do frame/janela pai (efeito Modal)
    if parent && not :wx.is_null(parent) do
      :wxWindow.disable(parent)
    end

    # Cria um processo separado para gerenciar a UI e mensagens do diálogo
    dialog_pid = spawn_link(fn ->
      :wx.set_env(wx_env)

      width = Keyword.get(opts, :width, 450)
      height = Keyword.get(opts, :height, 320)
      data = Keyword.get(opts, :data, nil)
      disable_close = Keyword.get(opts, :disable_close, false)

      dialog = :wxDialog.new(
        parent,
        -1,
        String.to_charlist(title),
        [
          size: {width, height},
          style: 536870912 ||| 2048 ||| 64 # wxDEFAULT_DIALOG_STYLE | wxRESIZE_BORDER
        ]
      )
      :wxWindow.setBackgroundColour(dialog, {255, 255, 255})

      # Injeta dados passados na inicialização do diálogo nas propriedades do nó de conteúdo
      content_node = if data do
        %{content_node | props: Map.put(content_node.props, :dialog_data, data)}
      else
        content_node
      end

      main_sizer = :wxBoxSizer.new(@wxVERTICAL)
      :wxWindow.setSizer(dialog, main_sizer)

      # Configura o dicionário de processo local
      Process.put(:wx_material_events, %{})
      Process.put({dialog, :dialog_ref}, dialog)
      Process.put({dialog, :dialog_result}, nil)
      Process.put({dialog, :dialog_closed}, false)

      # Monta o conteúdo VDOM no diálogo
      mounted_content = WxMaterial.UI.mount(content_node, parent: dialog)
      :wxSizer.add(main_sizer, mounted_content, proportion: 1, flag: @wxEXPAND ||| @wxALL, border: 12)

      # Evento de fechamento
      :wxDialog.connect(dialog, :close_window)
      WxMaterial.UI.register_event(dialog, "close_window", fn _obj, _raw_event ->
        unless disable_close do
          close(dialog, nil)
        end
      end)

      # Evento ESC
      :wxDialog.connect(dialog, :char_hook)
      WxMaterial.UI.register_event(dialog, "char_hook", fn _obj, raw_event ->
        key = elem(elem(raw_event, 4), 4)
        if key == 27 and not disable_close do # ESC
          close(dialog, nil)
        else
          :wxEvent.skip(elem(raw_event, 4))
        end
      end)

      :wxWindow.layout(dialog)
      :wxWindow.centre(dialog)

      # Mostra a janela de forma modeless (não bloqueia mensagens do Erlang)
      :wxDialog.show(dialog)

      # Executa o loop de mensagens local para a janela do diálogo
      result = dialog_loop(dialog)

      :wxDialog.destroy(dialog)

      # Reabilita a janela pai
      if parent && not :wx.is_null(parent) do
        :wxWindow.enable(parent)
        :wxWindow.raise(parent)
      end

      # Devolve o resultado ao processo chamador
      send(caller_pid, {:dialog_closed, result})
    end)

    dialog_pid
  end

  defp dialog_loop(dialog) do
    receive do
      {:wx, _, _, _, _} = raw_event ->
        WxMaterial.UI.dispatch_event(raw_event)

        if Process.get({dialog, :dialog_closed}) do
          Process.get({dialog, :dialog_result})
        else
          dialog_loop(dialog)
        end

      _other ->
        dialog_loop(dialog)
    end
  end

  # Fecha o diálogo e define seu resultado de retorno
  def close(dialog, result \\ nil) do
    if not :wx.is_null(dialog) do
      Process.put({dialog, :dialog_result}, result)
      Process.put({dialog, :dialog_closed}, true)
    end
  end
end

defmodule WxMaterial.Components.DialogTitle do
  @moduledoc "Título formatado para caixas de diálogo."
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
    font = :wxFont.new(14, 74, 90, 92) # Size 14, Swiss, Normal, Bold
    :wxWindow.setFont(label, font)
    :wxWindow.setForegroundColour(label, {33, 33, 33})
    label
  end
end

defmodule WxMaterial.Components.DialogContent do
  @moduledoc "Área de conteúdo principal com suporte à rolagem automática."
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
    panel = :wxScrolledWindow.new(parent)
    :wxWindow.setBackgroundColour(panel, {255, 255, 255})
    :wxScrolledWindow.setScrollRate(panel, 0, 10)

    sizer = :wxBoxSizer.new(@wxVERTICAL)
    :wxWindow.setSizer(panel, sizer)

    children_widgets = mount_children_fn.(panel)

    Enum.each(children_widgets, fn {child_widget, child_props} ->
      proportion = Map.get(child_props, :proportion, 0)
      flag = Map.get(child_props, :flag, @wxEXPAND ||| @wxALL)
      border = Map.get(child_props, :border, 8)
      :wxSizer.add(sizer, child_widget, proportion: proportion, flag: flag, border: border)
    end)

    # Conecta resize
    :wxScrolledWindow.connect(panel, :size)
    WxMaterial.UI.register_event(panel, "size", fn p_widget, _raw_event ->
      :wxWindow.layout(p_widget)
      :wxScrolledWindow.fitInside(p_widget)
    end)

    if ref_fun = Map.get(props, :ref) do
      if is_function(ref_fun, 1), do: ref_fun.(panel)
    end

    :wxWindow.layout(panel)
    panel
  end
end

defmodule WxMaterial.Components.DialogActions do
  @moduledoc "Linha inferior para agrupamento de botões de ação."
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

    align = Map.get(props, :align, :end)

    if align == :end or align == :center do
      :wxSizer.add(sizer, 0, 0, proportion: 1)
    end

    children_widgets = mount_children_fn.(panel)

    Enum.each(children_widgets, fn {child_widget, child_props} ->
      proportion = Map.get(child_props, :proportion, 0)
      flag = Map.get(child_props, :flag, @wxALL)
      border = Map.get(child_props, :border, 6)
      :wxSizer.add(sizer, child_widget, proportion: proportion, flag: flag, border: border)
    end)

    if align == :center do
      :wxSizer.add(sizer, 0, 0, proportion: 1)
    end

    :wxWindow.layout(panel)
    panel
  end
end
