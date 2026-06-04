defmodule WxMaterial.Components.Checkbox do
  @moduledoc """
  Boolean field backed by wxCheckBox.
  Implementa o modelo funcional e sem estado.
  """
  alias WxMaterial.Node
  import Bitwise

  @wxALIGN_RIGHT 512
  @wxCHK_3STATE 4096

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
    label = Map.get(props, :label, "Checkbox")
    checked = Map.get(props, :checked, false)
    disabled = Map.get(props, :disabled, false)
    label_position = Map.get(props, :label_position, :after)
    three_state = Map.get(props, :three_state, false)
    indeterminate = Map.get(props, :indeterminate, false)
    form_pid = Map.get(props, :form_pid)
    field_name = Map.get(props, :field_name)

    # Configura o estilo com base nas propriedades
    style = 0
    style = if label_position == :before, do: style ||| @wxALIGN_RIGHT, else: style
    style = if three_state or indeterminate, do: style ||| @wxCHK_3STATE, else: style

    checkbox = :wxCheckBox.new(parent, -1, String.to_charlist(label), style: style)
    :wxCheckBox.connect(checkbox, :command_checkbox_clicked)

    # Define o valor inicial
    if indeterminate do
      :wxCheckBox.set3StateValue(checkbox, 2)
    else
      :wxCheckBox.setValue(checkbox, checked)
    end

    # Define se está desabilitado
    if disabled do
      :wxWindow.disable(checkbox)
    end

    if form_pid && field_name do
      WxMaterial.Components.FormContext.register_field(form_pid, field_name, {self(), checkbox})
    end

    # Registra eventos de erros e validação
    WxMaterial.UI.register_event(checkbox, :set_error, {__MODULE__, :handle_set_error, []})
    WxMaterial.UI.register_event(checkbox, :clear_error, {__MODULE__, :handle_clear_error, []})

    checkbox
  end

  # Tratamento de evento de clique delegado
  def handle_event("checkbox_clicked", checkbox, props) do
    val = :wxCheckBox.get3StateValue(checkbox)
    checked = (val == 1)

    form_pid = Map.get(props, :form_pid)
    field_name = Map.get(props, :field_name)

    if form_pid && field_name do
      WxMaterial.Components.FormContext.update_field(form_pid, field_name, checked)
    end

    if on_change = Map.get(props, :on_change) do
      if is_function(on_change, 1) do
        on_change.(checked)
      end
    end
  end

  def handle_event(_event, _checkbox, _props), do: :ok

  # Callbacks visuais de erro
  def handle_set_error(checkbox, _msg) do
    try do
      if not :wx.is_null(checkbox) do
        :wxCheckBox.setForegroundColour(checkbox, {211, 47, 47})
        :wxWindow.setBackgroundColour(checkbox, {253, 236, 234})
        :wxWindow.refresh(checkbox)
      end
    rescue
      _ -> :ok
    end
  end

  def handle_clear_error(checkbox) do
    try do
      if not :wx.is_null(checkbox) do
        :wxCheckBox.setForegroundColour(checkbox, {33, 33, 33})
        :wxWindow.setBackgroundColour(checkbox, {255, 255, 255})
        :wxWindow.refresh(checkbox)
      end
    rescue
      _ -> :ok
    end
  end
end
