defmodule WxAdminUiEx.Views.RadioButtonDemo do
  use GenServer
  import Bitwise

  alias WxMaterial.Components.{
    Card,
    Text,
    Row,
    RadioGroup,
    RadioButton,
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

    state = %{
      widget: panel,
      wx_env: wx_env,
      selected_food: "pizza",
      selected_car: "volvo",
      selected_gender: nil,
      log: []
    }

    vdom = render_vdom(state)
    root_widget = WxMaterial.UI.mount(vdom, parent: panel, wx_env: wx_env)

    main_sizer = :wxBoxSizer.new(8)
    :wxSizer.add(main_sizer, root_widget, proportion: 1, flag: 8192 ||| 240, border: 20)

    :wxWindow.setSizer(panel, main_sizer)
    :wxWindow.layout(panel)

    {:ok, state}
  end

  defp render_vdom(state) do
    ScrolledWindow.new([proportion: 1], [
      Text.new(content: "Demonstração do Componente Radio Button", variant: :headline),
      Text.new(content: "Botões de rádio permitem que o usuário selecione uma opção dentre um conjunto. Similar ao <input type=\"radio\"> com estilo Material Design.", variant: :caption),

      Card.new([], [
        Text.new(content: "1. Grupo de Rádio Básico (Seleção Única)", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "Selecione sua comida favorita:", variant: :caption),
        Text.new(content: "Valor selecionado: #{state.selected_food}", variant: :caption, foreground_colour: {92, 6, 28}),

        RadioGroup.new([
          value: state.selected_food,
          on_change: fn val -> send(__MODULE__, {:food_selected, val}) end
        ], [
          RadioButton.new(value: "pizza", label: "Pizza"),
          RadioButton.new(value: "hamburguer", label: "Hambúrguer"),
          RadioButton.new(value: "sushi", label: "Sushi"),
          RadioButton.new(value: "salada", label: "Salada")
        ])
      ]),

      Card.new([], [
        Text.new(content: "2. Grupo Horizontal com LabelPosition Before", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "Selecione um carro:", variant: :caption),
        Text.new(content: "Carro selecionado: #{state.selected_car}", variant: :caption, foreground_colour: {92, 6, 28}),

        RadioGroup.new([
          value: state.selected_car,
          orientation: :horizontal,
          label_position: :before,
          on_change: fn val -> send(__MODULE__, {:car_selected, val}) end
        ], [
          RadioButton.new(value: "volvo", label: "Volvo"),
          RadioButton.new(value: "audi", label: "Audi"),
          RadioButton.new(value: "bmw", label: "BMW"),
          RadioButton.new(value: "tesla", label: "Tesla")
        ])
      ]),

      Card.new([], [
        Text.new(content: "3. Grupo com Opção Desabilitada", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "A última opção está desabilitada:", variant: :caption),

        RadioGroup.new([
          value: state.selected_gender,
          on_change: fn val -> send(__MODULE__, {:gender_selected, val}) end
        ], [
          RadioButton.new(value: "masculino", label: "Masculino"),
          RadioButton.new(value: "feminino", label: "Feminino"),
          RadioButton.new(value: "outro", label: "Outro"),
          RadioButton.new(value: "prefiro_nao_dizer", label: "Prefiro não dizer", disabled: true)
        ])
      ]),

      Card.new([], [
        Text.new(content: "4. Grupos Independentes lado a lado", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "Dois grupos separados na mesma linha:", variant: :caption),

        Row.new([], [
          RadioGroup.new([
            value: "1",
            on_change: fn val -> send(__MODULE__, {:size_selected, val}) end
          ], [
            RadioButton.new(value: "1", label: "Pequeno"),
            RadioButton.new(value: "2", label: "Médio"),
            RadioButton.new(value: "3", label: "Grande")
          ]),
          RadioGroup.new([
            value: "azul",
            on_change: fn val -> send(__MODULE__, {:color_selected, val}) end
          ], [
            RadioButton.new(value: "vermelho", label: "Vermelho"),
            RadioButton.new(value: "azul", label: "Azul"),
            RadioButton.new(value: "verde", label: "Verde")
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
  def handle_info({:food_selected, val}, state) do
    {:noreply, %{state | selected_food: val}}
  end

  @impl true
  def handle_info({:car_selected, val}, state) do
    {:noreply, %{state | selected_car: val}}
  end

  @impl true
  def handle_info({:gender_selected, val}, state) do
    {:noreply, %{state | selected_gender: val}}
  end

  @impl true
  def handle_info({:size_selected, _val}, state) do
    {:noreply, state}
  end

  @impl true
  def handle_info({:color_selected, _val}, state) do
    {:noreply, state}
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
