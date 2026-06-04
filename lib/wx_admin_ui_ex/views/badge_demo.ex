defmodule WxAdminUiEx.Views.BadgeDemo do
  @moduledoc """
  Demonstração das variações do componente Badge.
  """
  use GenServer
  import Bitwise

  alias WxMaterial.Components.{
    Card,
    Text,
    Button,
    Row,
    Badge,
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
        Text.new(content: "Demonstração do Componente Badge", variant: :headline),
        Text.new(content: "Badges são pequenos descritores de status para elementos visuais.", variant: :caption),

        # 1. Badge Overview (Tamanhos)
        Card.new([], [
          Text.new(content: "1. Visão Geral (Tamanhos)", variant: :body, foreground_colour: {74, 10, 24}),
          Text.new(content: "Badges em elementos de texto com tamanho Pequeno, Médio e Grande.", variant: :caption),

          Row.new([], [
            Badge.new([content: "4", size: :medium], [
              Text.new(content: "Texto com badge médio", variant: :body)
            ]),
            Badge.new([content: "1", size: :small], [
              Text.new(content: "Texto com badge pequeno (sem número)", variant: :body)
            ]),
            Badge.new([content: "99", size: :large], [
              Text.new(content: "Texto com badge grande", variant: :body)
            ])
          ])
        ]),

        # 2. Badge Position & Overlap
        Card.new([], [
          Text.new(content: "2. Posicionamento e Sobreposição (Overlap)", variant: :body, foreground_colour: {74, 10, 24}),
          Text.new(content: "Posicionamento do badge antes/depois, acima/abaixo, e desativação do overlap.", variant: :caption),

          Row.new([], [
            Badge.new([content: "8", position: :above_before], [
              Button.new(label: "Badge na Esquerda (Before)")
            ]),
            Badge.new([content: "OK", position: :below_after], [
              Button.new(label: "Badge Embaixo/Direita")
            ]),
            Badge.new([content: "4", overlap: false], [
              Text.new(content: "Texto com Badge e Overlap desativado", variant: :body)
            ])
          ])
        ]),

        # 3. Badge Visibility
        Card.new([], [
          Text.new(content: "3. Visibilidade Dinâmica", variant: :body, foreground_colour: {74, 10, 24}),
          Text.new(content: "Clique no botão para alternar a visibilidade do badge.", variant: :caption),

          Row.new([], [
            Badge.new([
              content: "7",
              ref: fn ref -> Process.put(:toggleable_badge_ref, ref) end
            ], [
              Button.new(
                label: "Alternar Visibilidade do Badge",
                on_click: fn -> send(self(), :toggle_badge) end
              )
            ])
          ])
        ]),

        # 4. Badges em Ícones/Emojis
        Card.new([], [
          Text.new(content: "4. Badge em Ícones / Emojis", variant: :body, foreground_colour: {74, 10, 24}),
          Text.new(content: "Normalmente aplicado a ícones de notificação, perfil ou carrinho.", variant: :caption),

          Row.new([], [
            Badge.new([content: "15", size: :medium], [
              Text.new(content: "🏠", variant: :headline)
            ]),
            Badge.new([content: "3", size: :medium, color: {211, 47, 47}], [
              Text.new(content: "🔔", variant: :headline)
            ]),
            Badge.new([content: "9+", size: :large], [
              Text.new(content: "🛒", variant: :headline)
            ])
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
      badge_hidden: false
    }

    {:ok, state}
  end

  @impl true
  def handle_call(:get_widget, _from, state) do
    {:reply, state.widget, state}
  end

  @impl true
  def handle_info(:toggle_badge, state) do
    new_hidden = !state.badge_hidden
    badge_ref = Process.get(:toggleable_badge_ref)
    if badge_ref do
      WxMaterial.Components.Badge.set_hidden(badge_ref, new_hidden)
    end
    {:noreply, %{state | badge_hidden: new_hidden}}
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
end
