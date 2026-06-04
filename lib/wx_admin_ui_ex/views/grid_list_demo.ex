defmodule WxAdminUiEx.Views.GridListDemo do
  @moduledoc """
  Demonstração do componente GridList (mat-grid-list) com colunas, row_height, gutter_size e spans personalizados nos tiles.
  """
  use GenServer
  import Bitwise

  alias WxMaterial.Components.{
    Card,
    Text,
    GridList,
    GridTile,
    GridTileHeader,
    GridTileFooter,
    ScrolledWindow
  }

  def start_link(opts) do
    GenServer.start_link(__MODULE__, opts, name: __MODULE__)
  end

  @impl true
  def init(opts) do
    parent = Keyword.fetch!(opts, :parent)
    wx_env = Keyword.fetch!(opts, :wx_env)
    :wx.set_env(wx_env)

    panel = :wxPanel.new(parent)
    :wxWindow.setBackgroundColour(panel, {245, 245, 245})

    sizer = :wxBoxSizer.new(8) # wxVERTICAL
    :wxWindow.setSizer(panel, sizer)

    state = %{
      widget: panel,
      sizer: sizer,
      wx_env: wx_env
    }

    update_ui(state)

    {:ok, state}
  end

  defp update_ui(state) do
    :wxWindow.freeze(state.widget)
    :wxSizer.clear(state.sizer, delete_windows: true)

    vdom = render_vdom(state)
    root_widget = WxMaterial.UI.mount(vdom, parent: state.widget, wx_env: state.wx_env)

    :wxSizer.add(state.sizer, root_widget, proportion: 1, flag: 8192 ||| 240, border: 20)

    :wxWindow.layout(state.widget)
    :wxWindow.thaw(state.widget)
  end

  defp render_vdom(_state) do
    ScrolledWindow.new([proportion: 1], [
      Text.new(content: "Demonstração do Componente Grid List", variant: :headline),
      Text.new(content: "O grid-list é uma visualização bidimensional para organizar blocos/células (Tiles) em layouts de grade flexíveis.", variant: :caption),

      # 1. Grid Básico (Layout 2x2 com Colspan/Rowspan)
      Card.new([], [
        Text.new(content: "1. Grade com Spans Personalizados", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "Demonstração de células ocupando múltiplas colunas ou linhas (Gutter = 8px).", variant: :caption),

        GridList.new([cols: 4, row_height: 90, gutter_size: 8], [
          GridTile.new([colspan: 3, rowspan: 1], [
            Text.new(content: "Tile 1 (colspan: 3, rowspan: 1)", variant: :body)
          ]),
          GridTile.new([colspan: 1, rowspan: 2], [
            Text.new(content: "Tile 2 (colspan: 1, rowspan: 2)", variant: :body)
          ]),
          GridTile.new([colspan: 1, rowspan: 1], [
            Text.new(content: "Tile 3", variant: :body)
          ]),
          GridTile.new([colspan: 2, rowspan: 1], [
            Text.new(content: "Tile 4 (colspan: 2)", variant: :body)
          ])
        ])
      ]),

      # 2. Grid com Cabeçalhos e Rodapés
      Card.new([], [
        Text.new(content: "2. Células com Cabeçalho e Rodapé", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "Uso de mat-grid-tile-header e mat-grid-tile-footer para legendas de células.", variant: :caption),

        GridList.new([cols: 3, row_height: 120, gutter_size: 6], [
          GridTile.new([], [
            GridTileHeader.new([], [Text.new(content: "Foto 1")]),
            Text.new(content: "Visualização central da imagem", variant: :caption),
            GridTileFooter.new([], [Text.new(content: "Autor: João")])
          ]),
          GridTile.new([], [
            GridTileHeader.new([], [Text.new(content: "Foto 2")]),
            Text.new(content: "Visualização central da imagem", variant: :caption),
            GridTileFooter.new([], [Text.new(content: "Autor: Maria")])
          ]),
          GridTile.new([], [
            GridTileHeader.new([], [Text.new(content: "Foto 3")]),
            Text.new(content: "Visualização central da imagem", variant: :caption),
            GridTileFooter.new([], [Text.new(content: "Autor: Pedro")])
          ])
        ])
      ])
    ])
  end

  @impl true
  def handle_call(:get_widget, _from, state) do
    {:reply, state.widget, state}
  end

  @impl true
  def handle_info({:wx, _, _, _, _} = raw_event, state) do
    WxMaterial.UI.dispatch_event(raw_event)
    {:noreply, state}
  end

  def handle_info(_msg, state) do
    {:noreply, state}
  end
end
