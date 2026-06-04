defmodule WxMaterial.Components.SnackBar do
  @moduledoc """
  Notificação temporária tipo SnackBar.
  Similar ao MatSnackBar do Angular Material.
  Exibe uma mensagem na parte inferior da tela com ação opcional.
  """
  import Bitwise

  def show(parent_frame, message, action \\ nil, opts \\ []) do
    duration = Keyword.get(opts, :duration, 3000)
    color = Keyword.get(opts, :color, {50, 50, 50})
    text_color = Keyword.get(opts, :text_color, {255, 255, 255})
    action_color = Keyword.get(opts, :action_color, {255, 215, 64})

    {frame_w, frame_h} = :wxFrame.getSize(parent_frame)
    snack_h = 48
    snack_y = frame_h - snack_h - 20

    snack = :wxPanel.new(parent_frame,
      size: {frame_w - 40, snack_h},
      pos: {20, snack_y})

    :wxWindow.setBackgroundColour(snack, color)
    :wxWindow.setForegroundColour(snack, text_color)

    sizer = :wxBoxSizer.new(4)
    :wxWindow.setSizer(snack, sizer)

    msg_text = :wxStaticText.new(snack, -1, String.to_charlist(message))
    :wxWindow.setForegroundColour(msg_text, text_color)
    font = :wxFont.new(11, 74, 90, 90)
    :wxWindow.setFont(msg_text, font)

    :wxWindow.setMinSize(msg_text, {frame_w - 200, -1})
    :wxSizer.add(sizer, msg_text, proportion: 1, flag: 128 ||| 8192, border: 10)

    if action do
      action_btn = :wxButton.new(snack, -1, String.to_charlist(action))
      :wxButton.setBackgroundColour(action_btn, color)
      :wxButton.setForegroundColour(action_btn, action_color)
      font_btn = :wxFont.new(10, 74, 90, 92)
      :wxButton.setFont(action_btn, font_btn)
      :wxSizer.add(sizer, action_btn, proportion: 0, flag: 128, border: 10)

      :wxButton.connect(action_btn, :command_button_clicked)
      WxMaterial.UI.register_event(action_btn, "click", fn ->
        :wxWindow.destroy(snack)
      end)
    end

    :wxWindow.show(snack)
    :wxWindow.layout(snack)
    :wxWindow.raise(snack)

    if duration > 0 do
      wx_env = :wx.get_env()
      spawn_link(fn ->
        :wx.set_env(wx_env)
        Process.sleep(duration)
        try do
          if not :wx.is_null(snack) do
            :wxWindow.destroy(snack)
          end
        rescue
          _ -> :ok
        end
      end)
    end

    snack
  end
end
