defmodule WxAdminUiEx.Views.CardDemo do
  @moduledoc """
  Demonstração do componente Card e suas subseções (Header, Content, Actions, Footer, Image, Avatar).
  """
  use GenServer
  import Bitwise

  alias WxMaterial.Components.{
    Card,
    CardHeader,
    CardTitle,
    CardSubtitle,
    CardAvatar,
    CardContent,
    CardActions,
    CardFooter,
    CardImage,
    CardTitleGroup,
    CardSmImage,
    CardMdImage,
    CardLgImage,
    Text,
    Button,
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
        Text.new(content: "Demonstração do Componente Card", variant: :headline),
        Text.new(content: "Cards são contêineres estruturados para organizar textos, fotos e ações sobre um assunto.", variant: :caption),

        # 1. Shiba Inu Card (Overview)
        Card.new([], [
          CardHeader.new([], [
            CardAvatar.new(content: "🐕"),
            CardTitle.new(content: "Shiba Inu"),
            CardSubtitle.new(content: "Dog Breed")
          ]),
          CardImage.new(src: "/home/sanonichan/projetos/wx_admin_ui_ex/shiba2.jpg", description: "📷 Foto de um Shiba Inu"),
          CardContent.new([], [
            Text.new(content: "O Shiba Inu é o menor das seis raças originais e distintas de cães spitz do Japão. Um cão pequeno e ágil que lida muito bem com terrenos montanhosos, o Shiba Inu foi originalmente criado para a caça.", variant: :body)
          ]),
          CardActions.new([align: :start], [
            Button.new(label: "CURTIR", appearance: :tonal),
            Button.new(label: "COMPARTILHAR", appearance: :text)
          ])
        ]),

        # 1.5. Card with Title Group and Small Side Image (CardTitleGroup & CardSmImage)
        Card.new([], [
          CardTitleGroup.new([], [
            CardTitle.new(content: "Shiba Inu (Title Group)"),
            CardSubtitle.new(content: "Card with Small Side Image"),
            CardSmImage.new(src: "/home/sanonichan/projetos/wx_admin_ui_ex/shiba2.jpg", description: "🐕")
          ]),
          CardContent.new([], [
            Text.new(content: "Neste exemplo, o título, subtítulo e a imagem lateral de tamanho pequeno (80x80) são combinados de forma compacta em uma única seção no topo do card usando o CardTitleGroup.", variant: :body)
          ]),
          CardActions.new([align: :start], [
            Button.new(label: "CURTIR", appearance: :tonal),
            Button.new(label: "COMPARTILHAR", appearance: :text)
          ])
        ]),

        # 1.6. Card with Title Group and Medium Side Image (CardTitleGroup & CardMdImage)
        Card.new([], [
          CardTitleGroup.new([], [
            CardTitle.new(content: "Destaque Médio"),
            CardSubtitle.new(content: "Card with Medium Side Image"),
            CardMdImage.new(src: "/home/sanonichan/projetos/wx_admin_ui_ex/shiba2.jpg", description: "🐕")
          ]),
          CardContent.new([], [
            Text.new(content: "Exemplo com imagem lateral de tamanho médio (110x110). Muito comum para listagens de produtos ou cards de perfil mais detalhados.", variant: :body)
          ])
        ]),

        # 1.7. Card with Title Group and Large Side Image (CardTitleGroup & CardLgImage)
        Card.new([], [
          CardTitleGroup.new([], [
            CardTitle.new(content: "Perfil Corporativo"),
            CardSubtitle.new(content: "Card with Large Side Image"),
            CardLgImage.new(src: "/home/sanonichan/projetos/wx_admin_ui_ex/shiba2.jpg", description: "🐕")
          ]),
          CardContent.new([], [
            Text.new(content: "Exemplo com imagem lateral de tamanho grande (150x150). Perfeito para perfis detalhados, biografias ou previews de mídias de alta resolução.", variant: :body)
          ])
        ]),

        # 2. Card com Alinhamento de Ações no Fim (align: :end)
        Card.new([], [
          CardHeader.new([], [
            CardTitle.new(content: "Ações Alinhadas no Fim"),
            CardSubtitle.new(content: "Configuração align: :end")
          ]),
          CardContent.new([], [
            Text.new(content: "O contêiner CardActions suporta a propriedade 'align: :end' que joga todos os botões automaticamente para o canto inferior direito do card.", variant: :body)
          ]),
          CardActions.new([align: :end], [
            Button.new(label: "DESCARREGAR", appearance: :text),
            Button.new(label: "SALVAR", appearance: :filled)
          ])
        ]),

        # 3. Card com Footer
        Card.new([], [
          CardHeader.new([], [
            CardAvatar.new(content: "📊"),
            CardTitle.new(content: "Relatório de Vendas"),
            CardSubtitle.new(content: "Setor Comercial")
          ]),
          CardContent.new([], [
            Text.new(content: "Os indicadores de vendas trimestrais mostram um crescimento constante de 15% em relação ao trimestre anterior, impulsionado pelas novas linhas de produtos de automação de processos industriais.", variant: :body)
          ]),
          CardFooter.new([], [
            Text.new(content: "Última atualização: hoje às 14:30", variant: :caption)
          ])
        ])
      ])

    root_widget = WxMaterial.UI.mount(vdom, parent: panel, wx_env: wx_env)

    main_sizer = :wxBoxSizer.new(@wxVERTICAL)
    :wxSizer.add(main_sizer, root_widget, proportion: 1, flag: @wxEXPAND ||| @wxALL, border: 20)

    :wxWindow.setSizer(panel, main_sizer)
    :wxWindow.layout(panel)

    state = %{
      widget: panel
    }

    {:ok, state}
  end

  @impl true
  def handle_call(:get_widget, _from, state) do
    {:reply, state.widget, state}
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
