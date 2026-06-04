defmodule WxAdminUiEx.Views.StepperDemo do
  use GenServer
  import Bitwise

  alias WxMaterial.Components.{
    Card,
    Text,
    Row,
    Input,
    Stepper,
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

    state = %{widget: panel, wx_env: wx_env}

    vdom = render_vdom()
    root_widget = WxMaterial.UI.mount(vdom, parent: panel, wx_env: wx_env)

    main_sizer = :wxBoxSizer.new(8)
    :wxSizer.add(main_sizer, root_widget, proportion: 1, flag: 8192 ||| 240, border: 20)

    :wxWindow.setSizer(panel, main_sizer)
    :wxWindow.layout(panel)

    {:ok, state}
  end

  defp render_vdom do
    ScrolledWindow.new([proportion: 1], [
      Text.new(content: "Demonstração do Componente Stepper", variant: :headline),
      Text.new(content: "Passos sequenciais estilo Material Design. Similar ao <mat-stepper>.", variant: :caption),

      Card.new([title: "Stepper Vertical"], [
        Stepper.new(orientation: :vertical, steps: [
          %{label: "Informações Pessoais", description: "Preencha seus dados", content: fn _parent ->
            Row.new([], [
              Input.new(placeholder: "Nome", value: ""),
              Input.new(placeholder: "Email", value: "")
            ])
          end},
          %{label: "Endereço", description: "Informe seu endereço", content: fn _parent ->
            Row.new([], [
              Input.new(placeholder: "Rua", value: ""),
              Input.new(placeholder: "Cidade", value: "")
            ])
          end},
          %{label: "Revisão", description: "Confirme os dados", content: fn _parent ->
            Text.new(content: "Revise as informações antes de finalizar.", variant: :body)
          end}
        ])
      ]),

      Card.new([title: "Stepper Horizontal"], [
        Stepper.new(orientation: :horizontal, steps: [
          %{label: "Carrinho", content: fn _parent ->
            Text.new(content: "Itens no carrinho: 3", variant: :body)
          end},
          %{label: "Pagamento", content: fn _parent ->
            Text.new(content: "Selecione a forma de pagamento.", variant: :body)
          end},
          %{label: "Confirmação", content: fn _parent ->
            Text.new(content: "Pedido confirmado!", variant: :body)
          end}
        ])
      ]),

      Card.new([title: "Stepper Linear"], [
        Stepper.new(linear: true, steps: [
          %{label: "Etapa 1", content: fn _parent -> Text.new(content: "Complete esta etapa.", variant: :body) end},
          %{label: "Etapa 2", content: fn _parent -> Text.new(content: "Você só chega aqui após etapa 1.", variant: :body) end}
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
