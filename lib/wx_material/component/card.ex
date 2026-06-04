defmodule WxMaterial.Components.Card do
  @moduledoc """
  Contêiner visual de agrupamento principal (Material Design Card).
  """
  alias WxMaterial.Node
  import Bitwise

  @wxVERTICAL 8
  @wxEXPAND 8192
  @wxALL 240

  # API Pura
  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  # Função de renderização (impura, chama :wx)
  def render(parent, _props, mount_children_fn) do
    card_panel = :wxPanel.new(parent)
    :wxWindow.setBackgroundColour(card_panel, {255, 255, 255})

    card_sizer = :wxBoxSizer.new(@wxVERTICAL)
    :wxWindow.setSizer(card_panel, card_sizer)

    # Monta os componentes filhos
    children_widgets = mount_children_fn.(card_panel)

    Enum.each(children_widgets, fn {child_widget, child_props} ->
      proportion = Map.get(child_props, :proportion, 0)
      flag = Map.get(child_props, :flag, @wxEXPAND ||| @wxALL)
      border = Map.get(child_props, :border, 10)

      :wxSizer.add(card_sizer, child_widget, proportion: proportion, flag: flag, border: border)
    end)

    :wxWindow.layout(card_panel)
    card_panel
  end
end

defmodule WxMaterial.Components.CardHeader do
  @moduledoc "Cabeçalho do card com suporte a avatar, título e subtítulo."
  alias WxMaterial.Node
  import Bitwise

  # API Pura
  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  def render(parent, _props, mount_children_fn) do
    panel = :wxPanel.new(parent)
    :wxWindow.setBackgroundColour(panel, {255, 255, 255})

    main_sizer = :wxBoxSizer.new(4) # wxHORIZONTAL = 4
    :wxWindow.setSizer(panel, main_sizer)

    children_widgets = mount_children_fn.(panel)

    # Separa o avatar dos outros elementos de texto
    {avatars, others} =
      Enum.split_with(children_widgets, fn {_widget, props} ->
        Map.get(props, :__avatar__, false)
      end)

    # 1. Adiciona avatar à esquerda
    Enum.each(avatars, fn {avatar_widget, _props} ->
      :wxSizer.add(main_sizer, avatar_widget, proportion: 0, flag: 64 ||| 240, border: 5) # wxALIGN_CENTER_VERTICAL | wxALL
    end)

    # 2. Adiciona os títulos em uma coluna vertical à direita
    if length(others) > 0 do
      text_sizer = :wxBoxSizer.new(8) # wxVERTICAL = 8
      Enum.each(others, fn {child_widget, _props} ->
        :wxSizer.add(text_sizer, child_widget, proportion: 0, flag: 8192) # wxEXPAND
      end)
      :wxSizer.add(main_sizer, text_sizer, proportion: 1, flag: 64 ||| 8192 ||| 240, border: 5)
    end

    :wxWindow.layout(panel)
    panel
  end
end

defmodule WxMaterial.Components.CardTitle do
  @moduledoc "Rótulo de título para cabeçalhos de cards."
  alias WxMaterial.Node

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  def render(parent, props, _mount_children_fn) do
    content = Map.get(props, :content, "")
    text = :wxStaticText.new(parent, -1, String.to_charlist(content))
    :wxWindow.setForegroundColour(text, {33, 33, 33})

    font = :wxFont.new(13, 74, 90, 92) # SWISS bold 13
    :wxStaticText.setFont(text, font)
    :wxFont.destroy(font)

    text
  end
end

defmodule WxMaterial.Components.CardSubtitle do
  @moduledoc "Rótulo de subtítulo secundário para cabeçalhos de cards."
  alias WxMaterial.Node

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  def render(parent, props, _mount_children_fn) do
    content = Map.get(props, :content, "")
    text = :wxStaticText.new(parent, -1, String.to_charlist(content))
    :wxWindow.setForegroundColour(text, {117, 117, 117}) # cinza secundário

    font = :wxFont.new(10, 74, 90, 90) # SWISS normal 10
    :wxStaticText.setFont(text, font)
    :wxFont.destroy(font)

    text
  end
end

defmodule WxMaterial.Components.CardAvatar do
  @moduledoc "Elemento circular para exibir imagem de perfil ou caractere de avatar."
  alias WxMaterial.Node
  import Bitwise

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props) |> Map.put(:__avatar__, true),
      children: children
    }
  end

  def render(parent, props, _mount_children_fn) do
    content = Map.get(props, :content, "👤")
    panel = :wxPanel.new(parent, size: {40, 40})
    :wxWindow.setBackgroundColour(panel, {240, 240, 240}) # Fundo circular cinza claro

    sizer = :wxBoxSizer.new(8) # wxVERTICAL
    :wxWindow.setSizer(panel, sizer)

    label = :wxStaticText.new(panel, -1, String.to_charlist(content))
    font = :wxFont.new(16, 74, 90, 90)
    :wxStaticText.setFont(label, font)
    :wxFont.destroy(font)

    :wxSizer.add(sizer, label, proportion: 0, flag: 64 ||| 128) # wxALIGN_CENTER_VERTICAL | wxALIGN_CENTER_HORIZONTAL

    :wxWindow.layout(panel)
    panel
  end
end

defmodule WxMaterial.Components.CardContent do
  @moduledoc "Corpo de conteúdo do card com espaçamento adequado."
  alias WxMaterial.Node
  import Bitwise

  @wxVERTICAL 8
  @wxEXPAND 8192
  @wxALL 240

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  def render(parent, _props, mount_children_fn) do
    panel = :wxPanel.new(parent)
    :wxWindow.setBackgroundColour(panel, {255, 255, 255})

    sizer = :wxBoxSizer.new(@wxVERTICAL)
    :wxWindow.setSizer(panel, sizer)

    children_widgets = mount_children_fn.(panel)

    Enum.each(children_widgets, fn {child_widget, child_props} ->
      proportion = Map.get(child_props, :proportion, 0)
      flag = Map.get(child_props, :flag, @wxEXPAND ||| @wxALL)
      border = Map.get(child_props, :border, 8)

      :wxSizer.add(sizer, child_widget, proportion: proportion, flag: flag, border: border)
    end)

    :wxWindow.layout(panel)
    panel
  end
end

defmodule WxMaterial.Components.CardActions do
  @moduledoc "Seção de ações do card, geralmente botões, com suporte a alinhamento start/end."
  alias WxMaterial.Node
  import Bitwise

  @wxALL 240

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  def render(parent, props, mount_children_fn) do
    align = Map.get(props, :align, :start) # :start, :end
    panel = :wxPanel.new(parent)
    :wxWindow.setBackgroundColour(panel, {255, 255, 255})

    sizer = :wxBoxSizer.new(4) # wxHORIZONTAL = 4
    :wxWindow.setSizer(panel, sizer)

    if align == :end do
      :wxSizer.addStretchSpacer(sizer)
    end

    children_widgets = mount_children_fn.(panel)

    Enum.each(children_widgets, fn {child_widget, child_props} ->
      proportion = Map.get(child_props, :proportion, 0)
      flag = Map.get(child_props, :flag, @wxALL)
      border = Map.get(child_props, :border, 6)

      :wxSizer.add(sizer, child_widget, proportion: proportion, flag: flag, border: border)
    end)

    :wxWindow.layout(panel)
    panel
  end
end

defmodule WxMaterial.Components.CardFooter do
  @moduledoc "Rodapé do card ancorado ao fundo."
  alias WxMaterial.Node
  import Bitwise

  @wxVERTICAL 8
  @wxEXPAND 8192
  @wxALL 240

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  def render(parent, _props, mount_children_fn) do
    panel = :wxPanel.new(parent)
    :wxWindow.setBackgroundColour(panel, {245, 245, 245}) # tom de cinza suave de fundo

    sizer = :wxBoxSizer.new(@wxVERTICAL)
    :wxWindow.setSizer(panel, sizer)

    children_widgets = mount_children_fn.(panel)

    Enum.each(children_widgets, fn {child_widget, child_props} ->
      proportion = Map.get(child_props, :proportion, 0)
      flag = Map.get(child_props, :flag, @wxEXPAND ||| @wxALL)
      border = Map.get(child_props, :border, 8)

      :wxSizer.add(sizer, child_widget, proportion: proportion, flag: flag, border: border)
    end)

    :wxWindow.layout(panel)
    panel
  end
end

defmodule WxMaterial.Components.CardImage do
  @moduledoc "Placeholder visual esticado que simula uma foto/imagem anexada ao card."
  alias WxMaterial.Node
  import Bitwise

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  def render(parent, props, _mount_children_fn) do
    src = Map.get(props, :src)
    description = Map.get(props, :description, "Imagem")

    if src && File.exists?(src) do
      panel = :wxPanel.new(parent, size: {-1, 200})
      wx_env = :wx.get_env()

      :wxPanel.connect(panel, :paint, [
        callback: fn _event, _obj ->
          :wx.set_env(wx_env)
          dc = :wxPaintDC.new(panel)
          {w, h} = :wxWindow.getSize(panel)

          try do
            img = :wxImage.new(String.to_charlist(src))
            scaled_img = :wxImage.scale(img, w, h)
            bmp = :wxBitmap.new(scaled_img)

            :wxPaintDC.drawBitmap(dc, bmp, {0, 0})

            :wxImage.destroy(img)
            :wxImage.destroy(scaled_img)
            :wxBitmap.destroy(bmp)
          rescue
            _ -> :ok
          end

          :wxPaintDC.destroy(dc)
        end
      ])

      panel
    else
      panel = :wxPanel.new(parent, size: {-1, 150})
      :wxWindow.setBackgroundColour(panel, {230, 210, 215}) # rosa/burgundy suave

      sizer = :wxBoxSizer.new(8) # wxVERTICAL
      :wxWindow.setSizer(panel, sizer)

      label = :wxStaticText.new(panel, -1, String.to_charlist(description))
      :wxWindow.setForegroundColour(label, {92, 6, 28})

      font = :wxFont.new(12, 74, 90, 92) # SWISS bold 12
      :wxStaticText.setFont(label, font)
      :wxFont.destroy(font)

      :wxSizer.add(sizer, label, proportion: 0, flag: 64 ||| 128) # wxALIGN_CENTER_VERTICAL | wxALIGN_CENTER_HORIZONTAL

      :wxWindow.layout(panel)
      panel
    end
  end
end

defmodule WxMaterial.Components.CardTitleGroup do
  @moduledoc "Grupo de título para combinar título, subtítulo e uma imagem lateral."
  alias WxMaterial.Node
  import Bitwise

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  def render(parent, _props, mount_children_fn) do
    panel = :wxPanel.new(parent)
    :wxWindow.setBackgroundColour(panel, {255, 255, 255})

    main_sizer = :wxBoxSizer.new(4) # wxHORIZONTAL = 4
    :wxWindow.setSizer(panel, main_sizer)

    children_widgets = mount_children_fn.(panel)

    # Separa imagens de outros elementos (títulos e subtítulos)
    {images, others} =
      Enum.split_with(children_widgets, fn {_widget, props} ->
        Map.has_key?(props, :__image_size__)
      end)

    # 1. Adiciona os títulos em uma coluna vertical à esquerda
    if length(others) > 0 do
      text_sizer = :wxBoxSizer.new(8) # wxVERTICAL = 8
      Enum.each(others, fn {child_widget, _props} ->
        :wxSizer.add(text_sizer, child_widget, proportion: 0, flag: 8192) # wxEXPAND
      end)
      # Adiciona o text_sizer ao main_sizer com proportion: 1 para ocupar o espaço restante
      :wxSizer.add(main_sizer, text_sizer, proportion: 1, flag: 64 ||| 8192 ||| 240, border: 5) # wxALIGN_CENTER_VERTICAL | wxEXPAND | wxALL
    end

    # 2. Adiciona a imagem à direita
    Enum.each(images, fn {image_widget, _props} ->
      :wxSizer.add(main_sizer, image_widget, proportion: 0, flag: 64 ||| 240, border: 5) # wxALIGN_CENTER_VERTICAL | wxALL
    end)

    :wxWindow.layout(panel)
    panel
  end

  def render_image(parent, props, width, height) do
    src = Map.get(props, :src)
    description = Map.get(props, :description, "Img")

    if src && File.exists?(src) do
      panel = :wxPanel.new(parent, size: {width, height})
      wx_env = :wx.get_env()

      :wxPanel.connect(panel, :paint, [
        callback: fn _event, _obj ->
          :wx.set_env(wx_env)
          dc = :wxPaintDC.new(panel)
          {w, h} = :wxWindow.getSize(panel)

          try do
            img = :wxImage.new(String.to_charlist(src))
            scaled_img = :wxImage.scale(img, w, h)
            bmp = :wxBitmap.new(scaled_img)

            :wxPaintDC.drawBitmap(dc, bmp, {0, 0})

            :wxImage.destroy(img)
            :wxImage.destroy(scaled_img)
            :wxBitmap.destroy(bmp)
          rescue
            _ -> :ok
          end

          :wxPaintDC.destroy(dc)
        end
      ])

      panel
    else
      # Placeholder se imagem não existir
      panel = :wxPanel.new(parent, size: {width, height})
      :wxWindow.setBackgroundColour(panel, {230, 210, 215})

      sizer = :wxBoxSizer.new(8) # wxVERTICAL
      :wxWindow.setSizer(panel, sizer)

      label = :wxStaticText.new(panel, -1, String.to_charlist(description))
      :wxWindow.setForegroundColour(label, {92, 6, 28})

      font = :wxFont.new(9, 74, 90, 92) # SWISS bold 9
      :wxStaticText.setFont(label, font)
      :wxFont.destroy(font)

      :wxSizer.add(sizer, label, proportion: 0, flag: 64 ||| 128) # wxALIGN_CENTER_VERTICAL | wxALIGN_CENTER_HORIZONTAL

      :wxWindow.layout(panel)
      panel
    end
  end
end

defmodule WxMaterial.Components.CardSmImage do
  @moduledoc "Imagem pequena para título do card (80x80px)."
  alias WxMaterial.Node

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props) |> Map.put(:__image_size__, :sm),
      children: children
    }
  end

  def render(parent, props, _mount_children_fn) do
    WxMaterial.Components.CardTitleGroup.render_image(parent, props, 80, 80)
  end
end

defmodule WxMaterial.Components.CardMdImage do
  @moduledoc "Imagem média para título do card (110x110px)."
  alias WxMaterial.Node

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props) |> Map.put(:__image_size__, :md),
      children: children
    }
  end

  def render(parent, props, _mount_children_fn) do
    WxMaterial.Components.CardTitleGroup.render_image(parent, props, 110, 110)
  end
end

defmodule WxMaterial.Components.CardLgImage do
  @moduledoc "Imagem grande para título do card (150x150px)."
  alias WxMaterial.Node

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props) |> Map.put(:__image_size__, :lg),
      children: children
    }
  end

  def render(parent, props, _mount_children_fn) do
    WxMaterial.Components.CardTitleGroup.render_image(parent, props, 150, 150)
  end
end
