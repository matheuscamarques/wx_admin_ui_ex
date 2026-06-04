defmodule WxMaterial.Components.Table do
  @moduledoc """
  Tabela de dados estilo Material Design.
  Similar ao <mat-table> do Angular Material.
  Usa wxListCtrl no modo report para exibir dados em grade.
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
    columns = Map.get(props, :columns, [])
    data = Map.get(props, :data, [])

    list = :wxListCtrl.new(parent, style: 52 ||| 128 ||| 4)

    :wxWindow.setBackgroundColour(list, {255, 255, 255})
    :wxWindow.setMinSize(list, {-1, 200})

    Enum.with_index(columns, fn col, idx ->
      :wxListCtrl.insertColumn(list, idx, String.to_charlist(col[:label] || col),
        width: col[:width] || 100)
    end)

    Enum.with_index(data, fn row, row_idx ->
      :wxListCtrl.insertItem(list, row_idx, "")

      row_values = if is_map(row) do
        Enum.map(columns, fn col ->
          key = col[:key] || col
          to_string(Map.get(row, key, ""))
        end)
      else
        row
      end

      Enum.with_index(row_values, fn val, col_idx ->
        :wxListCtrl.setItem(list, row_idx, col_idx, String.to_charlist(val))
      end)
    end)

    WxMaterial.UI.register_event(list, "list_item_selected", fn ->
      idx = :wxListCtrl.getNextItem(list, -1)
      if idx >= 0 && idx < length(data) do
        row = Enum.at(data, idx)
        if on_row_click = Map.get(props, :on_row_click) do
          on_row_click.(row, idx)
        end
      end
    end)

    list
  end
end
