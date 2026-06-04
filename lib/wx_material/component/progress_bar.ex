defmodule WxMaterial.Components.ProgressBar do
  @moduledoc """
  Componente de barra de progresso horizontal (Material Design Progress Bar).
  Suporta modos determinate, indeterminate, buffer e query.
  """
  alias WxMaterial.Node

  def new(props \\ [], children \\ []) do
    %Node{
      module: __MODULE__,
      props: Map.new(props),
      children: children
    }
  end

  def render(parent, props, _mount_children_fn) do
    mode = Map.get(props, :mode, :determinate) # :determinate, :indeterminate, :buffer, :query
    value = Map.get(props, :value, 0)
    range = Map.get(props, :range, 100)

    gauge = :wxGauge.new(parent, -1, range, [style: 4]) # wxGA_HORIZONTAL = 4
    :wxWindow.setBackgroundColour(gauge, {255, 255, 255})
    :wxWindow.setMinSize(gauge, {-1, 6}) # Altura slim elegante de 6px

    # Cor do progresso (Vinho / Bordeaux WxMaterial)
    :wxWindow.setForegroundColour(gauge, {120, 10, 40})

    case mode do
      :determinate ->
        :wxGauge.setValue(gauge, value)

      :buffer ->
        :wxGauge.setValue(gauge, value)

      other when other in [:indeterminate, :query] ->
        # Inicia loop concorrente de animação em background
        wx_env = :wx.get_env()
        spawn_link(fn ->
          :wx.set_env(wx_env)
          pulse_loop(gauge)
        end)
    end

    gauge
  end

  defp pulse_loop(gauge) do
    Process.sleep(80)
    try do
      if not :wx.is_null(gauge) do
        :wxGauge.pulse(gauge)
        pulse_loop(gauge)
      end
    rescue
      _ -> :ok
    end
  end
end
