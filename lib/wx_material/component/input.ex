defmodule WxMaterial.Components.Input do
  @moduledoc """
  Campo de texto base do Design System.
  Implementa o modelo funcional e sem estado.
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

  # Função de renderização (impura, chama :wx)
  def render(parent, props, _mount_children_fn) do
    placeholder = Map.get(props, :placeholder, "")
    form_pid = Map.get(props, :form_pid)
    field_name = Map.get(props, :field_name)

    input = :wxTextCtrl.new(parent, -1, value: String.to_charlist(placeholder), style: 0)
    :wxWindow.setMinSize(input, {-1, 34})

    :wxTextCtrl.connect(input, :command_text_updated)
    :wxTextCtrl.connect(input, :set_focus)
    :wxTextCtrl.connect(input, :kill_focus)

    # Cor inicial do placeholder
    :wxTextCtrl.setForegroundColour(input, {180, 180, 180})

    if form_pid && field_name do
      WxMaterial.Components.FormContext.register_field(form_pid, field_name, {self(), input})
    end

    # Registra tratadores de erro
    WxMaterial.UI.register_event(input, :set_error, {__MODULE__, :handle_set_error, []})
    WxMaterial.UI.register_event(input, :clear_error, {__MODULE__, :handle_clear_error, [props]})

    input
  end

  # Eventos de UI delegados
  def handle_event("input", input, props) do
    new_value = :wxTextCtrl.getValue(input) |> to_string()
    placeholder = Map.get(props, :placeholder, "")
    form_pid = Map.get(props, :form_pid)
    field_name = Map.get(props, :field_name)

    if new_value != placeholder do
      if form_pid && field_name do
        WxMaterial.Components.FormContext.update_field(form_pid, field_name, new_value)
      end
    end
  end

  def handle_event("focus", input, props) do
    current_val = :wxTextCtrl.getValue(input) |> to_string()
    placeholder = Map.get(props, :placeholder, "")

    if current_val == placeholder do
      :wxTextCtrl.setValue(input, ~c"")
    end
    :wxTextCtrl.setForegroundColour(input, {33, 33, 33})
  end

  def handle_event("blur", input, props) do
    current_val = :wxTextCtrl.getValue(input) |> to_string()
    placeholder = Map.get(props, :placeholder, "")
    form_pid = Map.get(props, :form_pid)
    field_name = Map.get(props, :field_name)

    if current_val == "" or current_val == placeholder do
      :wxTextCtrl.setValue(input, String.to_charlist(placeholder))
      :wxTextCtrl.setForegroundColour(input, {180, 180, 180})

      if form_pid && field_name do
        WxMaterial.Components.FormContext.update_field(form_pid, field_name, nil)
      end
    else
      :wxTextCtrl.setForegroundColour(input, {33, 33, 33})
    end
  end

  def handle_event(_event, _input, _props), do: :ok

  # Handlers de visualização de erro
  def handle_set_error(input, _msg) do
    try do
      if not :wx.is_null(input) do
        :wxTextCtrl.setForegroundColour(input, {211, 47, 47})
        :wxWindow.setBackgroundColour(input, {253, 236, 234})
        :wxWindow.refresh(input)
      end
    rescue
      _ -> :ok
    end
  end

  def handle_clear_error(input, props) do
    try do
      if not :wx.is_null(input) do
        current_val = :wxTextCtrl.getValue(input) |> to_string()
        placeholder = Map.get(props, :placeholder, "")

        if current_val == placeholder do
          :wxTextCtrl.setForegroundColour(input, {180, 180, 180})
        else
          :wxTextCtrl.setForegroundColour(input, {33, 33, 33})
        end

        :wxWindow.setBackgroundColour(input, {255, 255, 255})
        :wxWindow.refresh(input)
      end
    rescue
      _ -> :ok
    end
  end
end
