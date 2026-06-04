defmodule WxMaterial.Components.Autocomplete do
  @moduledoc """
  Dropdown flutuante estilo Web (Material Design).
  Usa uma janela transiente (Overlay) para exibir as opções enquanto o usuário digita.
  Implementa o modelo funcional e usa o dicionário de processo para seu estado.
  """
  alias WxMaterial.Node
  import Bitwise

  @wxBORDER_NONE 2097152
  @wxFRAME_NO_TASKBAR 32768
  @wxFRAME_FLOAT_ON_PARENT 8192
  @wxBORDER_SIMPLE 33554432
  @wxK_RETURN 13
  @wxK_UP 315
  @wxK_DOWN 317
  @wxK_ESCAPE 27

  # API Pura
  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  # Helpers de Estado
  defp get_state(widget) do
    Process.get({widget, :state})
  end

  defp put_state(_widget, state) do
    Process.put({state.input, :state}, state)
    Process.put({state.listbox, :state}, state)
  end

  # Função de renderização (impura, chama :wx)
  def render(parent, props, _mount_children_fn) do
    choices = Map.get(props, :choices, [])
    label = Map.get(props, :label)
    form_pid = Map.get(props, :form_pid)
    field_name = Map.get(props, :field_name)

    # Configurable properties
    display_with = Map.get(props, :display_with, fn val -> to_string(val) end)
    require_selection = Map.get(props, :require_selection, false)
    auto_active_first_option = Map.get(props, :auto_active_first_option, false)
    filter_fn = Map.get(props, :filter_fn, fn text, choice ->
      String.contains?(String.downcase(to_string(choice)), String.downcase(text))
    end)

    panel = :wxPanel.new(parent)
    sizer = :wxBoxSizer.new(8)
    :wxWindow.setSizer(panel, sizer)

    label_widget =
      if label do
        static_label = :wxStaticText.new(panel, -1, String.to_charlist(label))
        :wxWindow.setForegroundColour(static_label, {117, 117, 117})
        :wxSizer.add(sizer, static_label, flag: 64, border: 0)
        static_label
      else
        nil
      end

    {original_labels, label_to_value_map} = build_choices(choices, display_with)

    # Handle initial value
    initial_value = Map.get(props, :value)
    initial_label =
      case Enum.find(label_to_value_map, fn {_lbl, val} -> val == initial_value end) do
        {lbl, _val} -> lbl
        nil -> if initial_value, do: to_string(display_with.(initial_value)), else: ""
      end

    input = :wxTextCtrl.new(panel, -1, value: String.to_charlist(initial_label), style: @wxBORDER_NONE)
    :wxTextCtrl.connect(input, :command_text_updated)
    :wxTextCtrl.connect(input, :char_hook, skip: true)
    :wxTextCtrl.connect(input, :set_focus)
    :wxTextCtrl.connect(input, :kill_focus)
    :wxSizer.add(sizer, input, flag: 8192 ||| 64, border: 0)

    popup = :wxFrame.new(parent, -1, ~c"", style: @wxFRAME_NO_TASKBAR ||| @wxFRAME_FLOAT_ON_PARENT ||| @wxBORDER_SIMPLE)

    listbox = :wxListBox.new(popup, -1, choices: Enum.map(original_labels, &String.to_charlist/1), style: @wxBORDER_NONE)
    :wxListBox.connect(listbox, :command_listbox_selected)

    :wxWindow.layout(panel)

    if form_pid && field_name do
      WxMaterial.Components.FormContext.register_field(form_pid, field_name, {self(), panel})
      if initial_value do
        WxMaterial.Components.FormContext.update_field(form_pid, field_name, initial_value)
      end
    end

    state = %{
      widget: panel,
      input: input,
      popup: popup,
      listbox: listbox,
      label_widget: label_widget,
      original_labels: original_labels,
      label_to_value_map: label_to_value_map,
      form_pid: form_pid,
      field_name: field_name,
      value: initial_value,
      last_typed_text: initial_label,
      visible_labels: original_labels,
      props: props,
      display_with: display_with,
      require_selection: require_selection,
      auto_active_first_option: auto_active_first_option,
      filter_fn: filter_fn,
      last_confirmed_label: initial_label,
      last_confirmed_value: initial_value
    }
    put_state(input, state)

    WxMaterial.UI.register_event(input, "input", fn _widget, _raw_event ->
      handle_input_event(input)
    end)
    WxMaterial.UI.register_event(input, "char_hook", fn _widget, raw_event ->
      handle_char_hook(input, raw_event)
    end)
    WxMaterial.UI.register_event(input, "focus", fn _widget, _raw_event ->
      handle_focus_event(input)
    end)
    WxMaterial.UI.register_event(input, "blur", fn _widget, _raw_event ->
      handle_blur_event(input)
    end)
    WxMaterial.UI.register_event(input, "timeout", fn _widget, _raw_event ->
      handle_blur_timeout(input)
    end)
    WxMaterial.UI.register_event(listbox, "listbox_selected", fn _widget, _raw_event ->
      handle_listbox_selected(listbox)
    end)

    # Eventos de Erro
    WxMaterial.UI.register_event(panel, :set_error, fn msg ->
      handle_set_error(panel, msg, state)
    end)
    WxMaterial.UI.register_event(panel, :clear_error, fn ->
      handle_clear_error(panel, state)
    end)

    panel
  end

  # Eventos de UI delegados
  def handle_input_event(input) do
    state = get_state(input)
    raw_text = :wxTextCtrl.getValue(state.input) |> to_string()

    if raw_text != state.last_typed_text do
      # Apply filter_fn
      filtered_labels = Enum.filter(state.original_labels, fn label ->
        state.filter_fn.(raw_text, label)
      end)

      :wxListBox.clear(state.listbox)
      Enum.each(filtered_labels, fn label ->
        :wxListBox.append(state.listbox, String.to_charlist(label))
      end)

      if state.auto_active_first_option and length(filtered_labels) > 0 do
        :wxListBox.setSelection(state.listbox, 0)
      else
        :wxListBox.setSelection(state.listbox, -1)
      end

      if length(filtered_labels) > 0 do
        show_popup(state)
      else
        :wxWindow.hide(state.popup)
      end

      new_state = process_selection(state, raw_text)
      put_state(state.input, %{new_state | last_typed_text: raw_text, visible_labels: filtered_labels})
    end
  end

  def handle_focus_event(input) do
    state = get_state(input)
    raw_text = :wxTextCtrl.getValue(state.input) |> to_string()

    filtered_labels = Enum.filter(state.original_labels, fn label ->
      state.filter_fn.(raw_text, label)
    end)

    :wxListBox.clear(state.listbox)
    Enum.each(filtered_labels, fn label ->
      :wxListBox.append(state.listbox, String.to_charlist(label))
    end)

    if state.auto_active_first_option and length(filtered_labels) > 0 do
      :wxListBox.setSelection(state.listbox, 0)
    else
      :wxListBox.setSelection(state.listbox, -1)
    end

    if length(filtered_labels) > 0 do
      show_popup(state)
    else
      :wxWindow.hide(state.popup)
    end

    put_state(state.input, %{state | last_typed_text: raw_text, visible_labels: filtered_labels})
  end

  def handle_blur_event(input) do
    # Delay blur handling slightly so listbox clicks can be processed first
    Process.send_after(self(), {:wx, -1, input, :autocomplete, {:blur_timeout, :timeout}}, 150)
    :ok
  end

  def handle_blur_timeout(input) do
    state = get_state(input)
    if state do
      :wxWindow.hide(state.popup)

      if state.require_selection do
        current_text = :wxTextCtrl.getValue(state.input) |> to_string()

        # Find case-insensitive exact match
        matched_label = Enum.find(state.original_labels, fn label ->
          String.downcase(label) == String.downcase(current_text)
        end)

        if matched_label do
          # Exact match found - confirm it
          :wxTextCtrl.setValue(state.input, String.to_charlist(matched_label))
          new_state = process_selection(state, matched_label)
          confirmed_val = Map.get(state.label_to_value_map, matched_label)
          put_state(state.input, %{new_state |
            last_typed_text: matched_label,
            last_confirmed_label: matched_label,
            last_confirmed_value: confirmed_val
          })
        else
          # Reset back to last confirmed value
          :wxTextCtrl.setValue(state.input, String.to_charlist(state.last_confirmed_label))
          new_state = process_selection(state, state.last_confirmed_label)
          put_state(state.input, %{new_state | last_typed_text: state.last_confirmed_label})
        end
      else
        # Not requiring selection, but if it matches a label exactly, make sure it is considered confirmed
        current_text = :wxTextCtrl.getValue(state.input) |> to_string()
        matched_label = Enum.find(state.original_labels, fn label ->
          String.downcase(label) == String.downcase(current_text)
        end)

        if matched_label do
          confirmed_val = Map.get(state.label_to_value_map, matched_label)
          put_state(state.input, %{state |
            last_confirmed_label: matched_label,
            last_confirmed_value: confirmed_val
          })
        else
          put_state(state.input, %{state |
            last_confirmed_label: current_text,
            last_confirmed_value: current_text
          })
        end
      end
    end
  end

  def handle_listbox_selected(listbox) do
    state = get_state(listbox)
    selected_index = :wxListBox.getSelection(state.listbox)

    if selected_index >= 0 do
      selected_label = :wxListBox.getString(state.listbox, selected_index) |> to_string()

      :wxTextCtrl.setValue(state.input, String.to_charlist(selected_label))
      :wxTextCtrl.setInsertionPointEnd(state.input)
      :wxWindow.hide(state.popup)

      new_state = process_selection(state, selected_label)
      confirmed_val = Map.get(state.label_to_value_map, selected_label)
      put_state(state.input, %{new_state |
        last_typed_text: selected_label,
        last_confirmed_label: selected_label,
        last_confirmed_value: confirmed_val
      })
    end
  end

  def handle_char_hook(input, {:wx, _id, _obj, _data, {:wxKey, :char_hook, key_code, _x, _y, _control_down, _shift_down, _alt_down, _meta_down, _uni_char, _raw_code, _raw_flags}}) do
    state = get_state(input)
    cond do
      key_code == @wxK_DOWN and popup_visible?(state) ->
        new_state = move_selection(state, 1)
        put_state(input, new_state)

      key_code == @wxK_UP and popup_visible?(state) ->
        new_state = move_selection(state, -1)
        put_state(input, new_state)

      key_code == @wxK_RETURN and popup_visible?(state) ->
        new_state = confirm_visible_selection(state)
        put_state(input, new_state)

      key_code == @wxK_ESCAPE and popup_visible?(state) ->
        :wxWindow.hide(state.popup)
        :ok

      true ->
        :ok
    end
  end

  def handle_event(_event, _widget, _props), do: :ok

  # Validação de formulários e overlays
  defp process_selection(state, current_text) do
    selected_value =
      if current_text == "" do
        nil
      else
        Map.get(state.label_to_value_map, current_text, current_text)
      end

    if state.form_pid && state.field_name do
      WxMaterial.Components.FormContext.update_field(state.form_pid, state.field_name, selected_value)
    end

    %{state | value: selected_value}
  end

  defp popup_visible?(state) do
    state.visible_labels != [] and :wxWindow.isShown(state.popup)
  end

  defp move_selection(state, step) do
    visible_count = length(state.visible_labels)

    if visible_count == 0 do
      state
    else
      current_index = :wxListBox.getSelection(state.listbox)
      next_index =
        cond do
          current_index < 0 and step > 0 -> 0
          current_index < 0 and step < 0 -> visible_count - 1
          current_index + step < 0 -> 0
          current_index + step >= visible_count -> visible_count - 1
          true -> current_index + step
        end

      :wxListBox.setSelection(state.listbox, next_index)
      :wxListBox.setFirstItem(state.listbox, next_index)
      state
    end
  end

  defp confirm_visible_selection(state) do
    selected_index = :wxListBox.getSelection(state.listbox)

    if selected_index < 0 do
      state
    else
      selected_label = :wxListBox.getString(state.listbox, selected_index) |> to_string()
      :wxTextCtrl.setValue(state.input, String.to_charlist(selected_label))
      :wxTextCtrl.setInsertionPointEnd(state.input)
      :wxWindow.hide(state.popup)

      new_state = process_selection(state, selected_label)
      confirmed_val = Map.get(state.label_to_value_map, selected_label)
      %{new_state |
        last_typed_text: selected_label,
        last_confirmed_label: selected_label,
        last_confirmed_value: confirmed_val
      }
    end
  end

  # Callbacks visuais de erro
  def handle_set_error(panel, _msg, state) do
    try do
      if not :wx.is_null(panel) and not :wx.is_null(state.input) do
        :wxTextCtrl.setForegroundColour(state.input, {211, 47, 47})
        :wxWindow.setBackgroundColour(state.input, {253, 236, 234})
        if state.label_widget and not :wx.is_null(state.label_widget), do: :wxWindow.setForegroundColour(state.label_widget, {211, 47, 47})
        :wxWindow.refresh(panel)
      end
    rescue
      _ -> :ok
    end
  end

  def handle_clear_error(panel, state) do
    try do
      if not :wx.is_null(panel) and not :wx.is_null(state.input) do
        :wxTextCtrl.setForegroundColour(state.input, {33, 33, 33})
        :wxWindow.setBackgroundColour(state.input, {255, 255, 255})
        if state.label_widget and not :wx.is_null(state.label_widget), do: :wxWindow.setForegroundColour(state.label_widget, {117, 117, 117})
        :wxWindow.refresh(panel)
      end
    rescue
      _ -> :ok
    end
  end

  # Helpers de Construção
  defp build_choices(choices, display_with) do
    normalized = Enum.map(choices, fn
      {label, value} -> {to_string(label), value}
      val -> {to_string(display_with.(val)), val}
    end)

    original_labels = Enum.map(normalized, fn {label, _} -> label end)
    label_to_value_map = Enum.reduce(normalized, %{}, fn {label, val}, acc -> Map.put(acc, label, val) end)

    {original_labels, label_to_value_map}
  end

  defp show_popup(state) do
    {x, y} = :wxWindow.clientToScreen(state.input, {0, 0})
    {width, height} = :wxWindow.getSize(state.input)
    :wxWindow.move(state.popup, x, y + height)
    :wxWindow.setSize(state.popup, width, 150)
    :wxWindow.show(state.popup)
  end
end
