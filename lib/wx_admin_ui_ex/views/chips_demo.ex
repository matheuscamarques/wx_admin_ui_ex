defmodule WxAdminUiEx.Views.ChipsDemo do
  @moduledoc """
  Demonstração das variações do componente Chips (Chips Estáticos, Seleção/Listbox, e Grid conectado a entrada de dados).
  """
  use GenServer
  import Bitwise

  alias WxMaterial.Components.{
    Card,
    Text,
    Row,
    Button,
    Input,
    ScrolledWindow,
    ChipSet,
    ChipListbox,
    ChipGrid,
    Chip,
    ChipOption,
    ChipRow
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

    # FormContext para gerenciar o input de novas frutas
    {:ok, form_pid} = WxMaterial.Components.FormContext.start_link(schema: %{new_fruit: []})

    sizer = :wxBoxSizer.new(8) # wxVERTICAL
    :wxWindow.setSizer(panel, sizer)

    state = %{
      widget: panel,
      sizer: sizer,
      wx_env: wx_env,
      form_pid: form_pid,
      # Lista inicial de frutas no grid
      fruits: ["Maçã", "Banana", "Morango"]
    }

    # Renderiza a UI inicial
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

  defp render_vdom(state) do
    ScrolledWindow.new([proportion: 1], [
      Text.new(content: "Demonstração do Componente Chips", variant: :headline),
      Text.new(content: "Chips ajudam os usuários a visualizar informações, fazer seleções, filtrar conteúdos e inserir dados.", variant: :caption),

      # 1. Static Chips
      Card.new([], [
        Text.new(content: "1. Chips Estáticos", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "Chips não interativos usados para tags, palavras-chave ou rótulos.", variant: :caption),

        ChipSet.new([], [
          Chip.new(label: "Normal"),
          Chip.new(label: "Com Avatar", avatar: "👤"),
          Chip.new(label: "Desativado", disabled: true),
          Chip.new(label: "Tag Longa de Exemplo")
        ]),

        Text.new(content: "Chips Empilhados Verticalmente:", variant: :caption),
        ChipSet.new([stacked: true], [
          Chip.new(label: "Item A", avatar: "⭐"),
          Chip.new(label: "Item B", avatar: "⚡"),
          Chip.new(label: "Item C", avatar: "🔥")
        ])
      ]),

      # 2. Selection Chips (ChipListbox)
      Card.new([], [
        Text.new(content: "2. Chips de Seleção (Listbox)", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "Chips interativos para filtrar conteúdos ou escolher opções (seleção única/múltipla).", variant: :caption),

        ChipListbox.new([], [
          ChipOption.new(label: "Pequeno (S)"),
          ChipOption.new(label: "Médio (M)", selected: true),
          ChipOption.new(label: "Grande (L)"),
          ChipOption.new(label: "Extra Grande (XL)", disabled: true)
        ])
      ]),

      # 3. Dynamic Text Entry (ChipGrid)
      Card.new([], [
        Text.new(content: "3. Grid de Entrada Dinâmica (ChipGrid)", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "Associa uma lista de chips a um campo de digitação para inserção e remoção de dados.", variant: :caption),

        ChipGrid.new([],
          Enum.map(state.fruits, fn fruit ->
            ChipRow.new(
              label: fruit,
              avatar: "🍎",
              on_removed: fn -> send(self(), {:remove_fruit, fruit}) end
            )
          end)
        ),

        Row.new([], [
          Input.new(
            placeholder: "Digite o nome da fruta...",
            form_pid: state.form_pid,
            field_name: :new_fruit
          ),
          Button.new(
            label: "Adicionar",
            on_click: fn -> send(self(), :add_fruit) end
          )
        ])
      ])
    ])
  end

  @impl true
  def handle_call(:get_widget, _from, state) do
    {:reply, state.widget, state}
  end

  @impl true
  def handle_info(:add_fruit, state) do
    case WxMaterial.Components.FormContext.get_state(state.form_pid) do
      %{data: %{new_fruit: val}} when is_binary(val) and val != "" ->
        # Limpa o input no FormContext
        WxMaterial.Components.FormContext.put_field(state.form_pid, :new_fruit, "")

        new_fruits = state.fruits ++ [val]
        state = %{state | fruits: new_fruits}

        update_ui(state)
        {:noreply, state}

      _ ->
        {:noreply, state}
    end
  end

  @impl true
  def handle_info({:remove_fruit, fruit}, state) do
    new_fruits = List.delete(state.fruits, fruit)
    state = %{state | fruits: new_fruits}

    update_ui(state)
    {:noreply, state}
  end

  # Direciona cliques, focos, inputs e hooks do C++
  @impl true
  def handle_info({:wx, _, _, _, _} = raw_event, state) do
    WxMaterial.UI.dispatch_event(raw_event)
    {:noreply, state}
  end

  # Direciona validações do FormContext
  @impl true
  def handle_info({:field_notification, widget, message}, state) do
    WxMaterial.UI.dispatch_field_notification(widget, message)
    {:noreply, state}
  end

  def handle_info(_msg, state) do
    {:noreply, state}
  end

  @impl true
  def terminate(_reason, state) do
    if is_map(state) and Map.has_key?(state, :form_pid) do
      try do
        GenServer.stop(state.form_pid)
      catch
        :exit, _ -> :ok
      end
    end
    :ok
  end
end
