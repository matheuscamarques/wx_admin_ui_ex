defmodule WxAdminUiEx.Views.AutocompleteDemo do
  @moduledoc """
  Demonstração das variações do componente Autocomplete.
  """
  use GenServer
  import Bitwise

  alias WxMaterial.Components.{
    Card,
    Text,
    Button,
    Row,
    Autocomplete,
    ScrolledWindow,
    FieldWrapper
  }

  @wxVERTICAL 8
  @wxEXPAND 8192
  @wxALL 240

  def start_link(opts) do
    GenServer.start_link(__MODULE__, opts, name: __MODULE__)
  end

  @impl true
  def init(opts) do
    parent = Keyword.fetch!(opts, :parent)
    wx_env = Keyword.fetch!(opts, :wx_env)
    :wx.set_env(wx_env)

    # FormContext handles validation and saving states of our autcompletes
    {:ok, form_pid} = WxMaterial.Components.FormContext.start_link(schema: build_form_schema())

    # Main panel
    panel = :wxPanel.new(parent)
    :wxWindow.setBackgroundColour(panel, {245, 245, 245})

    # Filter function: prefix match starting from first letter
    prefix_filter_fn = fn text, choice ->
      String.starts_with?(String.downcase(to_string(choice)), String.downcase(text))
    end

    # DisplayWith function: maps an assignee map to a display name string
    display_assignee_fn = fn
      %{name: name} -> name
      nil -> ""
      other -> to_string(other)
    end

    vdom =
      ScrolledWindow.new([proportion: 1], [
        Text.new(content: "Demonstração do Componente Autocomplete", variant: :headline),
        Text.new(content: "O Autocomplete aprimora uma entrada de texto com um painel flutuante de sugestões.", variant: :caption),

        # 1. Simple Autocomplete
        Card.new([], [
          Text.new(content: "1. Autocomplete Simples", variant: :body, foreground_colour: {74, 10, 24}),
          Text.new(content: "Sugere números com base em qualquer parte do texto digitado.", variant: :caption),
          FieldWrapper.new([label: "Escolha um Número"], [
            Autocomplete.new(
              choices: ["One", "Two", "Three", "Four", "Five"],
              form_pid: form_pid,
              field_name: :simple_num
            )
          ])
        ]),

        # 2. Custom Prefix Filter
        Card.new([], [
          Text.new(content: "2. Filtro Customizado (Prefixo)", variant: :body, foreground_colour: {74, 10, 24}),
          Text.new(content: "Sugere estados do Brasil apenas se iniciarem com as letras digitadas.", variant: :caption),
          FieldWrapper.new([label: "Selecione o Estado"], [
            Autocomplete.new(
              choices: ["Acre", "Alagoas", "Amapá", "Amazonas", "Bahia", "Ceará", "Distrito Federal", "Espírito Santo", "Goiás", "Maranhão", "Mato Grosso", "Mato Grosso do Sul", "Minas Gerais", "Pará", "Paraíba", "Paraná", "Pernambuco", "Piauí", "Rio de Janeiro", "Rio Grande do Norte", "Rio Grande do Sul", "Rondônia", "Roraima", "Santa Catarina", "São Paulo", "Sergipe", "Tocantins"],
              filter_fn: prefix_filter_fn,
              form_pid: form_pid,
              field_name: :prefix_state
            )
          ])
        ]),

        # 3. Separate Control and Display Values
        Card.new([], [
          Text.new(content: "3. Controle e Visualização Distintos (displayWith)", variant: :body, foreground_colour: {74, 10, 24}),
          Text.new(content: "Armazena o objeto no formulário, mas exibe apenas o nome do responsável.", variant: :caption),
          FieldWrapper.new([label: "Responsável (Assignee)"], [
            Autocomplete.new(
              choices: [
                %{id: 101, name: "Alice Vance"},
                %{id: 102, name: "Bob Miller"},
                %{id: 103, name: "Charlie Chaplin"}
              ],
              display_with: display_assignee_fn,
              form_pid: form_pid,
              field_name: :assignee
            )
          ])
        ]),

        # 4. Require Selection
        Card.new([], [
          Text.new(content: "4. Seleção Obrigatória (requireSelection)", variant: :body, foreground_colour: {74, 10, 24}),
          Text.new(content: "Reseta o valor digitado se o usuário desfocar o campo sem selecionar uma opção válida.", variant: :caption),
          FieldWrapper.new([label: "Selecione uma Cor Primária"], [
            Autocomplete.new(
              choices: ["Red", "Green", "Blue"],
              require_selection: true,
              form_pid: form_pid,
              field_name: :color_required
            )
          ])
        ]),

        # 5. Automatically Highlight First Option
        Card.new([], [
          Text.new(content: "5. Auto-ativar Primeira Opção (autoActiveFirstOption)", variant: :body, foreground_colour: {74, 10, 24}),
          Text.new(content: "Destaca automaticamente a primeira sugestão enquanto o usuário digita.", variant: :caption),
          FieldWrapper.new([label: "Escolha uma Fruta"], [
            Autocomplete.new(
              choices: ["Apple", "Banana", "Cherry", "Date", "Elderberry"],
              auto_active_first_option: true,
              form_pid: form_pid,
              field_name: :fruit_auto
            )
          ])
        ]),

        # Action Buttons to print Form State
        Row.new([], [
          Button.new(
            label: "Verificar Estado do Formulário",
            on_click: fn ->
              form_state = WxMaterial.Components.FormContext.get_state(form_pid)
              send(self(), {:print_form_state, form_state.data})
            end
          )
        ])
      ])

    root_widget = WxMaterial.UI.mount(vdom, parent: panel, wx_env: wx_env)

    main_sizer = :wxBoxSizer.new(@wxVERTICAL)
    :wxSizer.add(main_sizer, root_widget, proportion: 1, flag: @wxEXPAND ||| @wxALL, border: 20)

    :wxWindow.setSizer(panel, main_sizer)
    :wxWindow.layout(panel)

    state = %{
      widget: panel,
      form_pid: form_pid
    }

    {:ok, state}
  end

  @impl true
  def handle_call(:get_widget, _from, state) do
    {:reply, state.widget, state}
  end

  @impl true
  def handle_info({:print_form_state, data}, state) do
    IO.puts("\n=== ESTADO DO FORMULÁRIO (AUTOCOMPLETE DEMO) ===")
    IO.inspect(data)
    IO.puts("==================================================\n")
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

  defp build_form_schema do
    %{
      simple_num: [],
      prefix_state: [],
      assignee: [],
      color_required: [],
      fruit_auto: []
    }
  end
end
