defmodule WxAdminUiEx.Views.ButtonToggleDemo do
  @moduledoc """
  Demonstração do componente ButtonToggleGroup e ButtonToggle.
  """
  use GenServer
  import Bitwise

  alias WxMaterial.Components.{
    Card,
    Text,
    Button,
    Row,
    ButtonToggleGroup,
    ButtonToggle,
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

    # FormContext to track select states
    {:ok, form_pid} = WxMaterial.Components.FormContext.start_link(schema: build_form_schema())

    panel = :wxPanel.new(parent)
    :wxWindow.setBackgroundColour(panel, {245, 245, 245})

    vdom =
      ScrolledWindow.new([proportion: 1], [
        Text.new(content: "Demonstração do Componente Button Toggle", variant: :headline),
        Text.new(content: "Botões de alternância ligados para seleção exclusiva (estilo rádio) ou múltipla (estilo checkbox).", variant: :caption),

        # 1. Exclusive Selection (Single)
        Card.new([], [
          Text.new(content: "1. Seleção Exclusiva (Estilo Radio)", variant: :body, foreground_colour: {74, 10, 24}),
          Text.new(content: "Permite escolher exatamente uma opção. O valor do grupo reflete o botão ativo.", variant: :caption),
          FieldWrapper.new([label: "Alinhamento do Texto"], [
            ButtonToggleGroup.new([
              form_pid: form_pid,
              field_name: :alignment
            ], [
              ButtonToggle.new(value: :left, label: "Esquerda", selected: true),
              ButtonToggle.new(value: :center, label: "Centro"),
              ButtonToggle.new(value: :right, label: "Direita")
            ])
          ])
        ]),

        # 2. Multiple Selection
        Card.new([], [
          Text.new(content: "2. Seleção Múltipla (Estilo Checkbox)", variant: :body, foreground_colour: {74, 10, 24}),
          Text.new(content: "Com 'multiple: true', múltiplos botões podem ser marcados ao mesmo tempo.", variant: :caption),
          FieldWrapper.new([label: "Estilo da Fonte"], [
            ButtonToggleGroup.new([
              form_pid: form_pid,
              field_name: :font_styles,
              multiple: true
            ], [
              ButtonToggle.new(value: :bold, label: "Negrito (Bold)", selected: true),
              ButtonToggle.new(value: :italic, label: "Itálico (Italic)"),
              ButtonToggle.new(value: :underline, label: "Sublinhado (Underline)", selected: true)
            ])
          ])
        ]),

        # 3. Vertical Orientation
        Card.new([], [
          Text.new(content: "3. Orientação Vertical", variant: :body, foreground_colour: {74, 10, 24}),
          Text.new(content: "O grupo pode ser orientado verticalmente usando a propriedade 'vertical: true'.", variant: :caption),
          FieldWrapper.new([label: "Selecione o Turno"], [
            ButtonToggleGroup.new([
              form_pid: form_pid,
              field_name: :shift,
              vertical: true
            ], [
              ButtonToggle.new(value: :morning, label: "Manhã"),
              ButtonToggle.new(value: :afternoon, label: "Tarde", selected: true),
              ButtonToggle.new(value: :night, label: "Noite")
            ])
          ])
        ]),

        # Action Buttons to print Form State
        Row.new([], [
          Button.new(
            label: "Verificar Seleção dos Toggles",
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
    IO.puts("\n=== SELEÇÃO DOS BUTTON TOGGLES ===")
    IO.inspect(data)
    IO.puts("====================================\n")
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
      alignment: [],
      font_styles: [],
      shift: []
    }
  end
end
