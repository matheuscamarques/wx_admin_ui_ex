defmodule WxMaterial.Node do
  @moduledoc """
  Representa um nó puro da árvore de interface (VDOM).
  Não possui efeitos colaterais ao ser criado.
  """

  @type t :: %__MODULE__{
    module: module(),
    props: map(),
    children: [t()]
  }

  defstruct [:module, :props, :children]
end
