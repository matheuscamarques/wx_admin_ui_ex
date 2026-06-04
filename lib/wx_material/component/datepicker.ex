defmodule WxMaterial.Components.DatePicker do
  @moduledoc """
  Wrapper funcional para o :wxDatePickerCtrl nativo.
  """
  alias WxMaterial.Node
  import Bitwise

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  def render(parent, props, _mount_children_fn) do
    disabled = Map.get(props, :disabled, false)
    value = Map.get(props, :value)
    min_val = Map.get(props, :min)
    max_val = Map.get(props, :max)
    form_pid = Map.get(props, :form_pid)
    field_name = Map.get(props, :field_name)

    picker = :wxDatePickerCtrl.new(parent, -1)

    # Aplica valor inicial
    apply_initial_value(picker, value)

    # Aplica min / max range
    apply_range(picker, min_val, max_val)

    # Aplica disabled
    if disabled do
      :wxWindow.disable(picker)
    end

    if form_pid && field_name do
      WxMaterial.Components.FormContext.register_field(form_pid, field_name, {self(), picker})
    end

    # Conecta eventos do wxWidgets
    :wxDatePickerCtrl.connect(picker, :date_changed)

    on_change = Map.get(props, :on_change)
    if on_change && is_function(on_change, 1) do
      WxMaterial.UI.register_event(picker, "date_changed", fn _obj, _raw_event ->
        on_change.(get_date_value(picker))
      end)
    end

    # Executa o callback de referência (ref)
    if ref_fun = Map.get(props, :ref) do
      if is_function(ref_fun, 1) do
        ref_fun.(picker)
      end
    end

    picker
  end

  defp apply_initial_value(picker, value) do
    datetime =
      case value do
        %Date{year: y, month: m, day: d} -> {{y, m, d}, {0, 0, 0}}
        {{y, m, d}, {h, min, s}} -> {{y, m, d}, {h, min, s}}
        _ -> nil
      end
    if datetime, do: :wxDatePickerCtrl.setValue(picker, datetime)
  end

  defp apply_range(picker, min_val, max_val) do
    min_dt = case min_val do
      %Date{year: y, month: m, day: d} -> {{y, m, d}, {0, 0, 0}}
      {{y, m, d}, {h, min, s}} -> {{y, m, d}, {h, min, s}}
      _ -> :undefined
    end

    max_dt = case max_val do
      %Date{year: y, month: m, day: d} -> {{y, m, d}, {0, 0, 0}}
      {{y, m, d}, {h, min, s}} -> {{y, m, d}, {h, min, s}}
      _ -> :undefined
    end

    if min_dt != :undefined or max_dt != :undefined do
      :wxDatePickerCtrl.setRange(picker, min_dt, max_dt)
    end
  end

  defp get_date_value(picker) do
    case :wxDatePickerCtrl.getValue(picker) do
      {{year, month, day}, _time} ->
        case Date.new(year, month, day) do
          {:ok, date} -> date
          _ -> nil
        end
      _ -> nil
    end
  end
end

defmodule WxMaterial.Components.DateRangePicker do
  @moduledoc "Componente de seleção de intervalo de datas (Date Range Picker)."
  alias WxMaterial.Node
  import Bitwise

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  def render(parent, props, _mount_children_fn) do
    panel = :wxPanel.new(parent)
    :wxWindow.setBackgroundColour(panel, {255, 255, 255})

    sizer = :wxBoxSizer.new(4) # wxHORIZONTAL = 4
    :wxWindow.setSizer(panel, sizer)

    picker_start = :wxDatePickerCtrl.new(panel, -1)
    separator = :wxStaticText.new(panel, -1, ~c" ate ")
    picker_end = :wxDatePickerCtrl.new(panel, -1)

    # Aplica valores iniciais se fornecidos
    apply_initial_value(picker_start, Map.get(props, :start_value))
    apply_initial_value(picker_end, Map.get(props, :end_value))

    # Aplica min / max se fornecidos
    apply_range(picker_start, Map.get(props, :min), Map.get(props, :max))
    apply_range(picker_end, Map.get(props, :min), Map.get(props, :max))

    # Desabilita se especificado
    if Map.get(props, :disabled, false) do
      :wxWindow.disable(picker_start)
      :wxWindow.disable(picker_end)
    end

    :wxSizer.add(sizer, picker_start, proportion: 1, flag: 8192 ||| 240, border: 2)
    :wxSizer.add(sizer, separator, proportion: 0, flag: 64 ||| 240, border: 5) # wxALIGN_CENTER_VERTICAL
    :wxSizer.add(sizer, picker_end, proportion: 1, flag: 8192 ||| 240, border: 2)

    # Conecta eventos para repassar on_change
    :wxDatePickerCtrl.connect(picker_start, :date_changed)
    :wxDatePickerCtrl.connect(picker_end, :date_changed)

    on_change = Map.get(props, :on_change)
    if on_change && is_function(on_change, 1) do
      handler = fn _obj, _raw_event ->
        s_val = get_date_value(picker_start)
        e_val = get_date_value(picker_end)
        on_change.(%{start: s_val, end: e_val})
      end
      WxMaterial.UI.register_event(picker_start, "date_changed", handler)
      WxMaterial.UI.register_event(picker_end, "date_changed", handler)
    end

    # Se fornecido ref, repassa o painel e os seletores
    if ref_fun = Map.get(props, :ref) do
      if is_function(ref_fun, 1), do: ref_fun.({picker_start, picker_end})
    end

    :wxWindow.layout(panel)
    panel
  end

  defp apply_initial_value(picker, value) do
    datetime =
      case value do
        %Date{year: y, month: m, day: d} -> {{y, m, d}, {0, 0, 0}}
        {{y, m, d}, {h, min, s}} -> {{y, m, d}, {h, min, s}}
        _ -> nil
      end
    if datetime, do: :wxDatePickerCtrl.setValue(picker, datetime)
  end

  defp apply_range(picker, min_val, max_val) do
    min_dt = case min_val do
      %Date{year: y, month: m, day: d} -> {{y, m, d}, {0, 0, 0}}
      {{y, m, d}, {h, min, s}} -> {{y, m, d}, {h, min, s}}
      _ -> :undefined
    end

    max_dt = case max_val do
      %Date{year: y, month: m, day: d} -> {{y, m, d}, {0, 0, 0}}
      {{y, m, d}, {h, min, s}} -> {{y, m, d}, {h, min, s}}
      _ -> :undefined
    end

    if min_dt != :undefined or max_dt != :undefined do
      :wxDatePickerCtrl.setRange(picker, min_dt, max_dt)
    end
  end

  defp get_date_value(picker) do
    case :wxDatePickerCtrl.getValue(picker) do
      {{year, month, day}, _time} ->
        case Date.new(year, month, day) do
          {:ok, date} -> date
          _ -> nil
        end
      _ -> nil
    end
  end
end
