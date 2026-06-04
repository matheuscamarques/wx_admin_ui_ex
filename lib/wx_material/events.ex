defmodule WxMaterial.Events do
  @moduledoc "Traduz os eventos do :wx para strings legíveis."

  # Eventos de Comando (Cliques, Inputs)
  def normalize(:wxCommand, :command_button_clicked), do: "click"
  def normalize(:wxCommand, :command_text_updated), do: "input"
  def normalize(:wxCommand, :command_choice_selected), do: "choice_selected"
  def normalize(:wxCommand, :command_checkbox_clicked), do: "checkbox_clicked"
  def normalize(:wxCommand, :command_listbox_selected), do: "listbox_selected"

  # Eventos de Mouse
  def normalize(:wxMouse, :enter_window), do: "mouse_enter"
  def normalize(:wxMouse, :leave_window), do: "mouse_leave"
  def normalize(:wxMouse, :left_down), do: "mouse_down"

  # Evento de focus
  def normalize(:wxFocus, :set_focus), do: "focus"
  def normalize(:wxFocus, :kill_focus), do: "blur"

  # Fallback
  def normalize(_, action), do: to_string(action)
end
