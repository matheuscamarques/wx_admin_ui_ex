defmodule WxMaterial.Components.GridList do
  @moduledoc """
  Componente de grade bidimensional (Material Design Grid List).
  Organiza células em colunas e linhas flexíveis.
  """
  alias WxMaterial.Node
  import Bitwise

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
    grid_panel = :wxPanel.new(parent)
    :wxWindow.setBackgroundColour(grid_panel, {245, 245, 245})

    cols = Map.get(props, :cols, 4)
    gutter_size = Map.get(props, :gutter_size, 4)
    row_height = Map.get(props, :row_height, 100)

    # Armazena o row_height e gutter no Process dictionary para os tiles acessarem durante o render
    Process.put(:current_grid_row_height, row_height)
    Process.put(:current_grid_gutter, gutter_size)

    children_widgets = mount_children_fn.(grid_panel)

    Process.delete(:current_grid_row_height)
    Process.delete(:current_grid_gutter)

    # Cria sizer GridBag
    sizer = :wxGridBagSizer.new(vgap: gutter_size, hgap: gutter_size)
    :wxWindow.setSizer(grid_panel, sizer)

    events = Process.get(:wx_material_events) || %{}

    # Layout dos tiles usando algoritmo de matriz de ocupação
    positioned_tiles = layout_grid(children_widgets, cols, events)

    Enum.each(positioned_tiles, fn {widget, {r, c}, {rs, cs}, _tile_props} ->
      :wxGridBagSizer.add(
        sizer, 
        widget, 
        {r, c}, 
        span: {rs, cs}, 
        flag: @wxEXPAND ||| @wxALL, 
        border: 2
      )
    end)

    # Deixa todas as colunas se expandirem proporcionalmente para preencher a largura
    Enum.each(0..(cols - 1), fn col_idx ->
      :wxGridBagSizer.addGrowableCol(sizer, col_idx)
    end)

    # Se a altura for do tipo "fit", tornamos as linhas expandíveis também
    if row_height == :fit or row_height == "fit" do
      max_row = Enum.reduce(positioned_tiles, 0, fn {_, {r, _}, {rs, _}, _}, acc -> max(acc, r + rs - 1) end)
      Enum.each(0..max_row, fn row_idx ->
        :wxGridBagSizer.addGrowableRow(sizer, row_idx)
      end)
    end

    :wxWindow.layout(grid_panel)
    grid_panel
  end

  # Algoritmo de empacotamento de grade com suporte a colspan e rowspan
  defp layout_grid(tiles, cols, events) do
    find_positions(tiles, cols, 0, 0, %{}, events)
  end

  defp find_positions([], _cols, _r, _c, _occupied, _events), do: []

  defp find_positions([{widget, tile_props} | rest], cols, r, c, occupied, events) do
    module = Map.get(events, {widget, :__module__})

    {colspan, rowspan} =
      if module == WxMaterial.Components.GridTile do
        cs = Map.get(tile_props, :colspan, 1)
        rs = Map.get(tile_props, :rowspan, 1)
        {min(cs, cols), rs}
      else
        {1, 1}
      end

    {found_r, found_c} = find_next_free(r, c, rowspan, colspan, cols, occupied)

    new_occupied =
      Enum.reduce(found_r..(found_r + rowspan - 1), occupied, fn curr_r, acc ->
        Enum.reduce(found_c..(found_c + colspan - 1), acc, fn curr_c, inner_acc ->
          Map.put(inner_acc, {curr_r, curr_c}, true)
        end)
      end)

    next_c = if found_c + colspan >= cols, do: 0, else: found_c + colspan
    next_r = if found_c + colspan >= cols, do: found_r + 1, else: found_r

    [
      {widget, {found_r, found_c}, {rowspan, colspan}, tile_props}
      | find_positions(rest, cols, next_r, next_c, new_occupied, events)
    ]
  end

  defp find_next_free(r, c, rowspan, colspan, cols, occupied) do
    cond do
      c + colspan > cols ->
        find_next_free(r + 1, 0, rowspan, colspan, cols, occupied)

      any_occupied?(r, c, rowspan, colspan, occupied) ->
        find_next_free(r, c + 1, rowspan, colspan, cols, occupied)

      true ->
        {r, c}
    end
  end

  defp any_occupied?(r, c, rowspan, colspan, occupied) do
    Enum.any?(r..(r + rowspan - 1), fn curr_r ->
      Enum.any?(c..(c + colspan - 1), fn curr_c ->
        Map.has_key?(occupied, {curr_r, curr_c})
      end)
    end)
  end
end

defmodule WxMaterial.Components.GridTile do
  @moduledoc "Célula individual da grade."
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
    tile_panel = :wxPanel.new(parent)
    :wxWindow.setBackgroundColour(tile_panel, {255, 255, 255})

    # Calcula altura mínima com base na configuração do pai
    row_height_val = Process.get(:current_grid_row_height, 100)
    gutter = Process.get(:current_grid_gutter, 4)
    rowspan = Map.get(props, :rowspan, 1)

    min_height =
      case row_height_val do
        :fit -> -1
        "fit" -> -1
        h when is_integer(h) -> rowspan * h + (rowspan - 1) * gutter
        h when is_binary(h) ->
          # Tenta parsear algo como "100px" ou "200"
          parsed_h = String.replace(h, "px", "") |> String.to_integer()
          rowspan * parsed_h + (rowspan - 1) * gutter
      end

    :wxWindow.setMinSize(tile_panel, {-1, min_height})

    children_widgets = mount_children_fn.(tile_panel)

    events = Process.get(:wx_material_events) || %{}

    # Agrupa filhos
    {header_widget, footer_widget, content_widgets} =
      Enum.reduce(children_widgets, {nil, nil, []}, fn {widget, p}, {h, f, c} ->
        module = Map.get(events, {widget, :__module__})
        case module do
          WxMaterial.Components.GridTileHeader -> {widget, f, c}
          WxMaterial.Components.GridTileFooter -> {h, widget, c}
          _ -> {h, f, [{widget, p} | c]}
        end
      end)
    content_widgets = Enum.reverse(content_widgets)

    sizer = :wxBoxSizer.new(@wxVERTICAL)
    :wxWindow.setSizer(tile_panel, sizer)

    if header_widget do
      :wxSizer.add(sizer, header_widget, proportion: 0, flag: @wxEXPAND)
    end

    # Adiciona conteúdo centralizado
    Enum.each(content_widgets, fn {w, _} ->
      :wxSizer.add(sizer, w, proportion: 1, flag: @wxEXPAND ||| @wxALL, border: 4)
    end)

    if footer_widget do
      :wxSizer.add(sizer, footer_widget, proportion: 0, flag: @wxEXPAND)
    end

    :wxWindow.layout(tile_panel)
    tile_panel
  end
end

defmodule WxMaterial.Components.GridTileHeader do
  @moduledoc "Cabeçalho com fundo cinza escuro para legenda superior do Tile."
  alias WxMaterial.Node

  @wxHORIZONTAL 4
  @wxALIGN_CENTER_VERTICAL 256

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  def render(parent, _props, mount_children_fn) do
    panel = :wxPanel.new(parent)
    :wxWindow.setBackgroundColour(panel, {60, 60, 60}) # Cinza escuro premium
    :wxWindow.setMinSize(panel, {-1, 28})

    sizer = :wxBoxSizer.new(@wxHORIZONTAL)
    :wxWindow.setSizer(panel, sizer)

    :wxSizer.add(sizer, 8, 0) # Margem esquerda

    children_widgets = mount_children_fn.(panel)

    Enum.each(children_widgets, fn {child_widget, _} ->
      # Força cor branca para textos no cabeçalho escuro
      try do
        :wxWindow.setForegroundColour(child_widget, {255, 255, 255})
      rescue
        _ -> :ok
      end
      :wxSizer.add(sizer, child_widget, proportion: 0, flag: @wxALIGN_CENTER_VERTICAL)
    end)

    :wxWindow.layout(panel)
    panel
  end
end

defmodule WxMaterial.Components.GridTileFooter do
  @moduledoc "Rodapé com fundo cinza escuro para legenda inferior do Tile."
  alias WxMaterial.Node

  @wxHORIZONTAL 4
  @wxALIGN_CENTER_VERTICAL 256

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  def render(parent, _props, mount_children_fn) do
    panel = :wxPanel.new(parent)
    :wxWindow.setBackgroundColour(panel, {60, 60, 60})
    :wxWindow.setMinSize(panel, {-1, 28})

    sizer = :wxBoxSizer.new(@wxHORIZONTAL)
    :wxWindow.setSizer(panel, sizer)

    :wxSizer.add(sizer, 8, 0)

    children_widgets = mount_children_fn.(panel)

    Enum.each(children_widgets, fn {child_widget, _} ->
      try do
        :wxWindow.setForegroundColour(child_widget, {255, 255, 255})
      rescue
        _ -> :ok
      end
      :wxSizer.add(sizer, child_widget, proportion: 0, flag: @wxALIGN_CENTER_VERTICAL)
    end)

    :wxWindow.layout(panel)
    panel
  end
end
