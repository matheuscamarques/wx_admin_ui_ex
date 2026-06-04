defmodule WxAdminUiEx.Views.Dashboard do
  @moduledoc """
  Painel principal de controle (Dashboard) com estatísticas e atalhos rápidos.
  Refatorado para a nova arquitetura declarativa/VDOM.
  """
  use GenServer
  import Bitwise

  alias WxMaterial.Components.{Card, Text, Button, Row}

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

    # Painel Principal do Dashboard
    panel = :wxPanel.new(parent)
    :wxWindow.setBackgroundColour(panel, {245, 245, 245})

    # Definição Declarativa da UI (Árvore de Nós)
    vdom =
      Card.new([], [
        Text.new(content: "Painel Geral de Controle", variant: :headline),

        # Linha de Cards de KPI
        Row.new([], [
          Card.new([proportion: 1], [
            Text.new(content: "Total de Clientes (PF)", variant: :caption),
            Text.new(content: "1.248", variant: :headline, foreground_colour: {92, 6, 28})
          ]),
          Card.new([proportion: 1], [
            Text.new(content: "Cadastros Ativos", variant: :caption),
            Text.new(content: "1.206", variant: :headline, foreground_colour: {50, 50, 50})
          ]),
          Card.new([proportion: 1], [
            Text.new(content: "Validação cadastral", variant: :caption),
            Text.new(content: "98.4%", variant: :headline, foreground_colour: {110, 110, 110})
          ])
        ]),

        # Bloco de Ações Rápidas (Card Grande)
        Card.new([], [
          Text.new(content: "Ações Rápidas", variant: :body, foreground_colour: {92, 6, 28}),
          Text.new(content: "Cadastre novos clientes no sistema de gerenciamento ERP administrativo utilizando o formulário completo.", variant: :caption),
          Button.new(
            label: "Iniciar Formulário de Cadastro PF",
            on_click: fn ->
              send(WxAdminUiEx.MainApp, {:navigate_to, :cadastro_pf})
            end,
            proportion: 0,
            flag: @wxEXPAND ||| @wxALL,
            border: 15
          )
        ])
      ])

    # Monta a árvore VDOM no painel físico
    root_widget = WxMaterial.UI.mount(vdom, parent: panel, wx_env: wx_env)

    # Cria o sizer principal para posicionar a árvore montada
    main_sizer = :wxBoxSizer.new(@wxVERTICAL)
    :wxSizer.add(main_sizer, root_widget, proportion: 1, flag: @wxEXPAND ||| @wxALL, border: 20)

    :wxWindow.setSizer(panel, main_sizer)
    :wxWindow.layout(panel)

    {:ok, %{widget: panel}}
  end

  @impl true
  def handle_call(:get_widget, _from, state) do
    {:reply, state.widget, state}
  end

  # Direciona os eventos físicos do C++ para o interpretador de eventos
  @impl true
  def handle_info({:wx, _, _, _, _} = raw_event, state) do
    WxMaterial.UI.dispatch_event(raw_event)
    {:noreply, state}
  end

  def handle_info(_msg, state), do: {:noreply, state}
end
