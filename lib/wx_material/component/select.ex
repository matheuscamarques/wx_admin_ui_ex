defmodule WxMaterial.Components.Select do
  @moduledoc """
  Dropdown field com suporte a busca/filtragem em tempo real (autocomplete).
  Implementa o modelo funcional usando o dicionário do processo para gerenciar o estado da filtragem.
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

  # Helpers de Estado
  defp get_state(combo) do
    Process.get({combo, :state})
  end

  defp put_state(combo, state) do
    Process.put({combo, :state}, state)
  end

  # Função de renderização (impura, chama :wx)
  def render(parent, props, _mount_children_fn) do
    choices = Map.get(props, :choices, [])
    form_pid = Map.get(props, :form_pid)
    field_name = Map.get(props, :field_name)

    {original_labels, label_to_value_map} = build_choices(choices)

    # Cria o combobox
    combo = :wxComboBox.new(
      parent, 
      -1, 
      value: ~c"", 
      choices: Enum.map(original_labels, &String.to_charlist/1),
      style: 0
    )

    :wxComboBox.connect(combo, :command_combobox_selected)
    :wxComboBox.connect(combo, :command_text_updated)
    :wxComboBox.connect(combo, :set_focus)
    :wxComboBox.connect(combo, :kill_focus)

    if form_pid && field_name do
      WxMaterial.Components.FormContext.register_field(form_pid, field_name, {self(), combo})
    end

    state = %{
      combo: combo,
      original_labels: original_labels,
      label_to_value_map: label_to_value_map,
      form_pid: form_pid,
      field_name: field_name,
      value: nil,
      last_typed_text: ""
    }
    put_state(combo, state)

    WxMaterial.UI.register_event(combo, :set_error, {__MODULE__, :handle_set_error, []})
    WxMaterial.UI.register_event(combo, :clear_error, {__MODULE__, :handle_clear_error, []})

    combo
  end

  # Eventos de UI delegados
  def handle_event("combobox_selected", combo, _props) do
    state = get_state(combo)
    raw_text = :wxComboBox.getValue(combo) |> to_string()
    new_state = process_selection(state, raw_text)
    put_state(combo, %{new_state | last_typed_text: raw_text})
  end

  def handle_event("input", combo, _props) do
    state = get_state(combo)
    raw_text = :wxComboBox.getValue(combo) |> to_string()

    if raw_text != state.last_typed_text do
      search_text = String.downcase(raw_text)
      insertion_point = :wxComboBox.getInsertionPoint(combo)

      filtered_labels =
        if search_text == "" do
          state.original_labels
        else
          Enum.filter(state.original_labels, fn label ->
            String.contains?(String.downcase(label), search_text)
          end)
        end

      :wxWindow.freeze(combo)
      :wxComboBox.clear(combo)
      Enum.each(filtered_labels, fn label ->
        :wxComboBox.append(combo, String.to_charlist(label))
      end)

      :wxComboBox.setValue(combo, String.to_charlist(raw_text))
      :wxComboBox.setInsertionPoint(combo, insertion_point)
      :wxWindow.thaw(combo)

      new_state = process_selection(state, raw_text)
      put_state(combo, %{new_state | last_typed_text: raw_text})
    end
  end

  def handle_event(_event, _combo, _props), do: :ok

  # Métodos de Validação
  defp process_selection(state, current_text) do
    selected_value = Map.get(state.label_to_value_map, current_text)

    if state.form_pid && state.field_name do
      WxMaterial.Components.FormContext.update_field(
        state.form_pid,
        state.field_name,
        selected_value
      )
    end

    %{state | value: selected_value}
  end

  # Callbacks visuais de erro
  def handle_set_error(combo, _msg) do
    try do
      if not :wx.is_null(combo) do
        :wxComboBox.setForegroundColour(combo, {211, 47, 47})
        :wxWindow.setBackgroundColour(combo, {253, 236, 234})
        :wxWindow.refresh(combo)
      end
    rescue
      _ -> :ok
    end
  end

  def handle_clear_error(combo) do
    try do
      if not :wx.is_null(combo) do
        :wxComboBox.setForegroundColour(combo, {33, 33, 33})
        :wxWindow.setBackgroundColour(combo, {255, 255, 255})
        :wxWindow.refresh(combo)
      end
    rescue
      _ -> :ok
    end
  end

  # Helpers de Escolhas
  defp build_choices(choices) do
    normalized_choices = Enum.map(choices, &normalize_choice/1)

    original_labels = Enum.map(normalized_choices, fn {label, _value} -> label end)

    label_to_value_map =
      Enum.reduce(normalized_choices, %{}, fn {label, value}, acc ->
        Map.put(acc, label, value)
      end)

    {original_labels, label_to_value_map}
  end

  defp normalize_choice({label, value}), do: {to_string(label), value}
  defp normalize_choice(%{label: label, value: value}), do: {to_string(label), value}
  defp normalize_choice(choice) when is_binary(choice), do: {choice, choice}
  defp normalize_choice(choice), do: {to_string(choice), choice}
end
