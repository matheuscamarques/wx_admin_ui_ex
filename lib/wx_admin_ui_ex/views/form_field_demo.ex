defmodule WxAdminUiEx.Views.FormFieldDemo do
  @moduledoc """
  Demonstração do componente FormField (mat-form-field) com aparência fill/outline, dicas, erros, prefixos e sufixos.
  """
  use GenServer
  import Bitwise

  alias WxMaterial.Components.{
    Card,
    Text,
    Row,
    Input,
    Button,
    ScrolledWindow,
    FormField,
    FormFieldLabel,
    FormFieldHint,
    FormFieldError,
    FormFieldPrefix,
    FormFieldSuffix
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

    # FormContext para validação em tempo real
    {:ok, form_pid} = WxMaterial.Components.FormContext.start_link(
      schema: %{
        email: [fn val -> if String.contains?(val || "", "@"), do: :ok, else: {:error, "E-mail inválido"} end],
        amount: [fn val -> if (val || "") != "", do: :ok, else: {:error, "Valor obrigatório"} end]
      }
    )

    state = %{
      widget: panel,
      sizer: sizer,
      wx_env: wx_env,
      form_pid: form_pid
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

  defp render_vdom(state) do
    ScrolledWindow.new([proportion: 1], [
      Text.new(content: "Demonstração do Componente Form Field", variant: :headline),
      Text.new(content: "O FormField empacota campos de entrada adicionando rótulos, sublinhados, dicas e mensagens de erro padronizadas.", variant: :caption),

      # 1. Aparência Fill vs Outline
      Card.new([], [
        Text.new(content: "1. Variações de Aparência", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "fill (padrão com preenchimento cinza e sublinhado) e outline (borda contínua).", variant: :caption),

        FormField.new([appearance: :fill], [
          FormFieldLabel.new(content: "Nome do Usuário", required: true),
          Input.new(placeholder: "Ex. João Silva"),
          FormFieldHint.new(content: "Insira seu nome completo")
        ]),

        FormField.new([appearance: :outline], [
          FormFieldLabel.new(content: "Apelido", required: false),
          Input.new(placeholder: "Como quer ser chamado"),
          FormFieldHint.new(content: "Opcional")
        ])
      ]),

      # 2. Validação e Erros Dinâmicos
      Card.new([], [
        Text.new(content: "2. Mensagens de Erro e Validação", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "Erros aparecem dinamicamente quando a validação do campo falha, ocultando a dica correspondente.", variant: :caption),

        FormField.new([appearance: :outline], [
          FormFieldLabel.new(content: "Endereço de E-mail", required: true),
          Input.new(
            placeholder: "exemplo@dominio.com",
            form_pid: state.form_pid,
            field_name: :email
          ),
          FormFieldHint.new(content: "Deve conter caractere '@'"),
          FormFieldError.new(content: "E-mail inválido")
        ]),

        Row.new([], [
          Button.new(
            label: "Validar Formulário", 
            appearance: :filled, 
            on_click: fn -> WxMaterial.Components.FormContext.validate_all(state.form_pid) end
          )
        ])
      ]),

      # 3. Prefixos e Sufixos
      Card.new([], [
        Text.new(content: "3. Prefixos e Sufixos", variant: :body, foreground_colour: {74, 10, 24}),
        Text.new(content: "Adiciona conteúdo de texto antes ou depois da caixa de texto do input.", variant: :caption),

        FormField.new([appearance: :fill], [
          FormFieldLabel.new(content: "Preço do Produto"),
          FormFieldPrefix.new(content: "R$ "),
          Input.new(
            placeholder: "0,00",
            form_pid: state.form_pid,
            field_name: :amount
          ),
          FormFieldSuffix.new(content: " à vista"),
          FormFieldHint.new(content: "Apenas números e vírgula")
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

  @impl true
  def handle_info({:field_notification, widget, message}, state) do
    WxMaterial.UI.dispatch_field_notification(widget, message)
    {:noreply, state}
  end

  def handle_info(_msg, state) do
    {:noreply, state}
  end
end
