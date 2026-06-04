defmodule WxAdminUiEx.Views.ButtonDemo do
  @moduledoc """
  Demonstração das variações e estados do componente Button.
  """
  use GenServer
  import Bitwise

  alias WxMaterial.Components.{
    Card,
    Text,
    Button,
    Row,
    ScrolledWindow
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

    panel = :wxPanel.new(parent)
    :wxWindow.setBackgroundColour(panel, {245, 245, 245})

    vdom =
      ScrolledWindow.new([proportion: 1], [
        Text.new(content: "Demonstração do Componente Button", variant: :headline),
        Text.new(content: "Botões do native <button> aprimorados com estilos Material Design.", variant: :caption),

        # 1. Button Overview (Appearances)
        Card.new([], [
          Text.new(content: "1. Estilos de Aparência (Appearances)", variant: :body, foreground_colour: {74, 10, 24}),
          Text.new(content: "Aparências disponíveis baseadas no nível de prioridade da ação.", variant: :caption),
          Row.new([], [
            Button.new(label: "Texto (Flat)", appearance: :text),
            Button.new(label: "Elevado (Elevated)", appearance: :elevated),
            Button.new(label: "Contorno (Outlined)", appearance: :outlined),
            Button.new(label: "Tonal (Tonal)", appearance: :tonal),
            Button.new(label: "Preenchido (Filled)", appearance: :filled)
          ])
        ]),

        # 2. Button Shapes (FAB, Mini FAB, Icon)
        Card.new([], [
          Text.new(content: "2. Formatos e Botões Flutuantes (FAB)", variant: :body, foreground_colour: {74, 10, 24}),
          Text.new(content: "Formatos circulares e estendidos recomendados para ícones.", variant: :caption),
          Row.new([], [
            Button.new(icon_before: "🏠", variant: :matIconButton, label: "Home Icon Button"),
            Button.new(icon_before: "➕", variant: :matFab, label: "FAB Button"),
            Button.new(icon_before: "🔔", variant: :matMiniFab, label: "Mini FAB Button"),
            Button.new(icon_before: "🏠", label: "Home", variant: :matFab, extended: true)
          ])
        ]),

        # 3. Icon Positioning
        Card.new([], [
          Text.new(content: "3. Posicionamento de Ícones", variant: :body, foreground_colour: {74, 10, 24}),
          Text.new(content: "Ícones projetados antes, depois ou em ambos os lados do texto.", variant: :caption),
          Row.new([], [
            Button.new(label: "Favoritar", icon_before: "❤️"),
            Button.new(label: "Enviar", icon_after: "➡️"),
            Button.new(label: "Navegar", icon_before: "⬅️", icon_after: "➡️")
          ])
        ]),

        # 4. Interactive Disabled Button
        Card.new([], [
          Text.new(content: "4. Desabilitado Interativo (disabledInteractive)", variant: :body, foreground_colour: {74, 10, 24}),
          Text.new(content: "Diferença entre o botão desabilitado nativo e o interativo que informa a causa do bloqueio.", variant: :caption),
          Row.new([], [
            Button.new(label: "Nativo Desabilitado", disabled: true),
            Button.new(
              label: "Desabilitado Interativo",
              disabled_interactive: true,
              on_click: fn ->
                send(self(), :show_disabled_reason)
              end
            )
          ])
        ]),

        # 5. Progress indicators (Spinner)
        Card.new([], [
          Text.new(content: "5. Indicadores de Progresso (Spinner)", variant: :body, foreground_colour: {74, 10, 24}),
          Text.new(content: "Clique no botão para iniciar um processo assíncrono fictício de 2 segundos.", variant: :caption),
          Row.new([], [
            Button.new(
              label: "Iniciar Carregamento",
              ref: fn ref -> Process.put(:loading_button_ref, ref) end,
              on_click: fn ->
                send(self(), :trigger_loading)
              end
            )
          ])
        ])
      ])

    root_widget = WxMaterial.UI.mount(vdom, parent: panel, wx_env: wx_env)

    main_sizer = :wxBoxSizer.new(@wxVERTICAL)
    :wxSizer.add(main_sizer, root_widget, proportion: 1, flag: @wxEXPAND ||| @wxALL, border: 20)

    :wxWindow.setSizer(panel, main_sizer)
    :wxWindow.layout(panel)

    state = %{
      widget: panel,
      dialog_parent: parent_frame(panel)
    }

    {:ok, state}
  end

  @impl true
  def handle_call(:get_widget, _from, state) do
    {:reply, state.widget, state}
  end

  @impl true
  def handle_info(:show_disabled_reason, state) do
    # Mostra mensagem amigável explicando o motivo
    md = :wxMessageDialog.new(state.dialog_parent, ~c"Este botão está bloqueado por segurança. Por favor, preencha todos os campos obrigatórios para prosseguir.", caption: ~c"Ação Indisponível")
    :wxMessageDialog.showModal(md)
    :wxMessageDialog.destroy(md)
    {:noreply, state}
  end

  @impl true
  def handle_info(:trigger_loading, state) do
    btn_ref = Process.get(:loading_button_ref)
    if btn_ref do
      WxMaterial.Components.Button.set_loading(btn_ref, true)
      Process.send_after(self(), {:stop_loading, btn_ref}, 2000)
    end
    {:noreply, state}
  end

  @impl true
  def handle_info({:stop_loading, btn_ref}, state) do
    WxMaterial.Components.Button.set_loading(btn_ref, false)
    {:noreply, state}
  end

  # Direciona cliques, focos, inputs e hooks do C++
  @impl true
  def handle_info({:wx, _, _, _, _} = raw_event, state) do
    WxMaterial.UI.dispatch_event(raw_event)
    {:noreply, state}
  end

  def handle_info(_msg, state) do
    {:noreply, state}
  end

  # Encontra o frame pai para vincular a caixa de diálogo modal
  defp parent_frame(window) do
    parent = :wxWindow.getParent(window)
    if :wx.is_null(parent) do
      window
    else
      parent_frame(parent)
    end
  end
end
