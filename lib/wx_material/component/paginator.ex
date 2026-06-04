defmodule WxMaterial.Components.Paginator do
  @moduledoc """
  Componente de paginação para tabelas e listas (Material Design Paginator).
  Contém seleção de itens por página, indicadores de intervalo e setas de navegação.
  """
  alias WxMaterial.Node
  import Bitwise

  @wxHORIZONTAL 4
  @wxALIGN_CENTER_VERTICAL 256
  @wxALL 240

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  def render(parent, props, _mount_children_fn) do
    # Parâmetros
    total_length = Map.get(props, :length, 100)
    page_size = Map.get(props, :page_size, 10)
    page_index = Map.get(props, :page_index, 0)
    page_size_options = Map.get(props, :page_size_options, [5, 10, 25, 50])
    on_page_change = Map.get(props, :on_page_change)

    # Painel principal
    panel = :wxPanel.new(parent)
    :wxWindow.setBackgroundColour(panel, {255, 255, 255})
    :wxWindow.setMinSize(panel, {-1, 48})

    sizer = :wxBoxSizer.new(@wxHORIZONTAL)
    :wxWindow.setSizer(panel, sizer)

    # Alinha os controles à direita (spacer flexível no início)
    :wxSizer.add(sizer, 0, 0, proportion: 1)

    # 1. Rótulo "Itens por página:"
    label = :wxStaticText.new(panel, -1, ~c"Itens por página:")
    font = :wxFont.new(9, 74, 90, 90) # Swiss, Normal, Regular
    :wxWindow.setFont(label, font)
    :wxWindow.setForegroundColour(label, {117, 117, 117})
    :wxSizer.add(sizer, label, proportion: 0, flag: @wxALIGN_CENTER_VERTICAL)
    :wxSizer.add(sizer, 8, 0)

    # 2. Dropdown de seleção do Page Size
    choices = Enum.map(page_size_options, &to_string/1)
    combo = :wxComboBox.new(
      panel,
      -1,
      value: String.to_charlist(to_string(page_size)),
      choices: Enum.map(choices, &String.to_charlist/1),
      style: 16 # wxCB_READONLY
    )
    :wxWindow.setFont(combo, font)
    :wxSizer.add(sizer, combo, proportion: 0, flag: @wxALIGN_CENTER_VERTICAL)

    # Conecta o evento de seleção do combo
    :wxComboBox.connect(combo, :command_combobox_selected)
    WxMaterial.UI.register_event(combo, "choice_selected", fn ->
      new_size = :wxComboBox.getValue(combo) |> to_string() |> String.to_integer()
      if on_page_change do
        on_page_change.(%{page_index: 0, page_size: new_size})
      end
    end)

    :wxSizer.add(sizer, 24, 0)

    # 3. Texto de intervalo (ex. 1 - 10 de 100)
    start_item = page_index * page_size + 1
    end_item = min(total_length, (page_index + 1) * page_size)
    range_str = "#{start_item} – #{end_item} de #{total_length}"

    range_label = :wxStaticText.new(panel, -1, String.to_charlist(range_str))
    :wxWindow.setFont(range_label, font)
    :wxWindow.setForegroundColour(range_label, {33, 33, 33})
    :wxSizer.add(sizer, range_label, proportion: 0, flag: @wxALIGN_CENTER_VERTICAL)

    :wxSizer.add(sizer, 24, 0)

    # 4. Botão "Anterior" (chevron_left)
    btn_prev = :wxButton.new(panel, -1, label: ~c"◀", style: 2) # flat style
    :wxWindow.setFont(btn_prev, font)
    has_prev = page_index > 0
    :wxWindow.enable(btn_prev, [enable: has_prev])
    :wxSizer.add(sizer, btn_prev, proportion: 0, flag: @wxALIGN_CENTER_VERTICAL ||| @wxALL, border: 4)

    if has_prev do
      :wxButton.connect(btn_prev, :command_button_clicked)
      WxMaterial.UI.register_event(btn_prev, "click", fn ->
        if on_page_change do
          on_page_change.(%{page_index: page_index - 1, page_size: page_size})
        end
      end)
    end

    # 5. Botão "Próximo" (chevron_right)
    btn_next = :wxButton.new(panel, -1, label: ~c"▶", style: 2)
    :wxWindow.setFont(btn_next, font)
    has_next = (page_index + 1) * page_size < total_length
    :wxWindow.enable(btn_next, [enable: has_next])
    :wxSizer.add(sizer, btn_next, proportion: 0, flag: @wxALIGN_CENTER_VERTICAL ||| @wxALL, border: 4)

    if has_next do
      :wxButton.connect(btn_next, :command_button_clicked)
      WxMaterial.UI.register_event(btn_next, "click", fn ->
        if on_page_change do
          on_page_change.(%{page_index: page_index + 1, page_size: page_size})
        end
      end)
    end

    :wxSizer.add(sizer, 16, 0)

    :wxWindow.layout(panel)
    panel
  end
end
