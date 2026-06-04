defmodule WxAdminUiEx.Views.BottomSheetDemo do
  @moduledoc """
  Demonstração do serviço e componente Bottom Sheet.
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

  alias WxMaterial.Components.BottomSheet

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

    # Descobre o root frame
    parent_frame = find_parent_frame(panel)

    vdom =
      ScrolledWindow.new([proportion: 1], [
        Text.new(content: "Demonstração do Componente Bottom Sheet", variant: :headline),
        Text.new(content: "O Bottom Sheet abre painéis a partir da parte inferior da tela, ideais para ações rápidas.", variant: :caption),

        # 1. Social Share Sheet (Overview)
        Card.new([], [
          Text.new(content: "1. Social Share Overview", variant: :body, foreground_colour: {74, 10, 24}),
          Text.new(content: "Abre um painel de compartilhamento simples. Clique em 'Slack' ou 'Google Chat' para ver o retorno.", variant: :caption),
          Row.new([], [
            Button.new(
              label: "Compartilhar Arquivo",
              on_click: fn ->
                BottomSheet.open(parent_frame, WxAdminUiEx.Views.BottomSheetDemo.SocialShareSheet.render_vdom(),
                  aria_label: "Compartilhar Cat Picture",
                  on_dismiss: fn result ->
                    send(self(), {:sheet_result, "Social Share", result})
                  end
                )
              end
            )
          ])
        ]),

        # 2. Data Sharing Sheet
        Card.new([], [
          Text.new(content: "2. Passando Dados para o Componente (MAT_BOTTOM_SHEET_DATA)", variant: :body, foreground_colour: {74, 10, 24}),
          Text.new(content: "Abre o painel injetando uma lista de nomes acessada via BottomSheet.get_data().", variant: :caption),
          Row.new([], [
            Button.new(
              label: "Enviar Nomes de Hobbits",
              on_click: fn ->
                BottomSheet.open(parent_frame, WxAdminUiEx.Views.BottomSheetDemo.HobbitSheet.render_vdom(),
                  aria_label: "Lista de Hobbits",
                  data: ["Frodo Baggins", "Bilbo Baggins", "Samwise Gamgee"],
                  on_dismiss: fn result ->
                    send(self(), {:sheet_result, "Hobbit Sheet", result})
                  end
                )
              end
            )
          ])
        ]),

        # 3. Disable Close Configuration
        Card.new([], [
          Text.new(content: "3. Configurações Globais / Restrições (disableClose)", variant: :body, foreground_colour: {74, 10, 24}),
          Text.new(content: "Abre um painel com 'disable_close: true'. O usuário não pode fechar a folha apertando ESC.", variant: :caption),
          Row.new([], [
            Button.new(
              label: "Exigir Resposta Formal",
              on_click: fn ->
                BottomSheet.open(parent_frame, WxAdminUiEx.Views.BottomSheetDemo.ForcedActionSheet.render_vdom(),
                  aria_label: "Termos Obrigatórios",
                  disable_close: true,
                  height: 200,
                  on_dismiss: fn result ->
                    send(self(), {:sheet_result, "Forced Action", result})
                  end
                )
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
      parent_frame: parent_frame
    }

    {:ok, state}
  end

  @impl true
  def handle_call(:get_widget, _from, state) do
    {:reply, state.widget, state}
  end

  @impl true
  def handle_info({:sheet_result, title, result}, state) do
    IO.puts("\n=== RETORNO DO BOTTOM SHEET (#{title}) ===")
    IO.inspect(result, label: "Resultado Recebido")
    IO.puts("==================================================\n")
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

  # Auxiliar recursivo para encontrar a janela top-level (:wxFrame)
  defp find_parent_frame(window) do
    parent = :wxWindow.getParent(window)
    if :wx.is_null(parent) do
      window
    else
      find_parent_frame(parent)
    end
  end
end

# --- Subcomponentes dos painéis visualizados no Bottom Sheet ---

defmodule WxAdminUiEx.Views.BottomSheetDemo.SocialShareSheet do
  @moduledoc "Visual do painel de compartilhamento social."
  alias WxMaterial.Components.{Card, Text, Button, Row}

  def render_vdom do
    Card.new([proportion: 1], [
      Text.new(content: "Compartilhar arquivo 'cat-picture.jpeg'", variant: :body, foreground_colour: {92, 6, 28}),
      Text.new(content: "Selecione uma das redes de comunicação interna para compartilhar:", variant: :caption),
      Row.new([], [
        Button.new(label: "Slack", on_click: fn -> WxMaterial.Components.BottomSheet.dismiss_current("Slack") end),
        Button.new(label: "Google Chat", on_click: fn -> WxMaterial.Components.BottomSheet.dismiss_current("Google Chat") end),
        Button.new(label: "Cancelar", on_click: fn -> WxMaterial.Components.BottomSheet.dismiss_current(nil) end)
      ])
    ])
  end
end

defmodule WxAdminUiEx.Views.BottomSheetDemo.HobbitSheet do
  @moduledoc "Visual do painel receptor de dados."
  alias WxMaterial.Components.{Card, Text, Button, Row}

  def render_vdom do
    data = WxMaterial.Components.BottomSheet.get_data() || []
    names_str = Enum.join(data, ", ")

    Card.new([proportion: 1], [
      Text.new(content: "Hobbits Recebidos via MAT_BOTTOM_SHEET_DATA", variant: :body, foreground_colour: {74, 10, 24}),
      Text.new(content: "Lista: #{names_str}", variant: :caption),
      Row.new([], [
        Button.new(label: "Confirmar Leitura", on_click: fn -> WxMaterial.Components.BottomSheet.dismiss_current("Leitura Confirmada") end)
      ])
    ])
  end
end

defmodule WxAdminUiEx.Views.BottomSheetDemo.ForcedActionSheet do
  @moduledoc "Visual do painel de ação forçada (bloqueio de escape)."
  alias WxMaterial.Components.{Card, Text, Button, Row}

  def render_vdom do
    Card.new([proportion: 1], [
      Text.new(content: "Termos e Condições do ERP", variant: :body, foreground_colour: {211, 47, 47}),
      Text.new(content: "O fechamento por ESC está desativado. Você precisa clicar nas ações abaixo.", variant: :caption),
      Row.new([], [
        Button.new(label: "Aceitar Contrato", on_click: fn -> WxMaterial.Components.BottomSheet.dismiss_current("Contrato Aceito") end),
        Button.new(label: "Recusar e Sair", on_click: fn -> WxMaterial.Components.BottomSheet.dismiss_current("Contrato Recusado") end)
      ])
    ])
  end
end
