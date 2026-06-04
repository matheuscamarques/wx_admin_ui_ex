defmodule WxAdminUiEx.MainApp do
  @moduledoc """
  Controlador principal e Casca (Layout) da aplicação.
  Totalmente dinâmico: constrói o menu e navega com base no WxAdminUiEx.Router.
  """
  use GenServer
  import Bitwise

  alias WxAdminUiEx.Router

  @wxHORIZONTAL 4
  @wxVERTICAL 8
  @wxEXPAND 8192
  @wxALL 240
  @wxFONTFAMILY_SWISS 74
  @wxFONTSTYLE_NORMAL 90
  @wxFONTWEIGHT_BOLD 92

  def start_link(_) do
    GenServer.start_link(__MODULE__, :ok, name: __MODULE__)
  end

  @impl true
  def init(:ok) do
    wx = :wx.new()
    env = :wx.get_env()

    frame = :wxFrame.new(wx, -1, ~c"Material CDK - Sistema ERP", size: {1000, 700})
    main_panel = :wxPanel.new(frame)
    main_sizer = :wxBoxSizer.new(@wxHORIZONTAL)

    # --- MENU LATERAL (SIDEBAR) ---
    sidebar = :wxScrolledWindow.new(main_panel, size: {250, -1})
    :wxWindow.setBackgroundColour(sidebar, {74, 10, 24})
    sidebar_sizer = :wxBoxSizer.new(@wxVERTICAL)
    :wxWindow.setSizer(sidebar, sidebar_sizer)
    :wxScrolledWindow.setScrollRate(sidebar, 0, 10)

    title_text = :wxStaticText.new(sidebar, -1, ~c"Menu Principal")
    :wxWindow.setForegroundColour(title_text, {255, 255, 255})
    font = :wxFont.new(14, @wxFONTFAMILY_SWISS, @wxFONTSTYLE_NORMAL, @wxFONTWEIGHT_BOLD)
    :wxStaticText.setFont(title_text, font)
    :wxSizer.add(sidebar_sizer, title_text, flag: @wxALL, border: 15)

    # GERAÇÃO DINÂMICA DO MENU BASEADO NO ROUTER
    # Retorna dois mapas: um para descobrir a rota pelo clique do botão, outro para estilizar o botão pela rota
    {btn_to_route, route_to_btn} = build_menu(sidebar, sidebar_sizer)

    :wxScrolledWindow.connect(sidebar, :size)
    :wxWindow.layout(sidebar)
    :wxScrolledWindow.fitInside(sidebar)

    # --- ÁREA DE CONTEÚDO (DIREITA) ---
    content_area = :wxPanel.new(main_panel)
    :wxWindow.setBackgroundColour(content_area, {245, 245, 245})
    content_sizer = :wxBoxSizer.new(@wxVERTICAL)
    :wxWindow.setSizer(content_area, content_sizer)

    # --- MONTAGEM DO LAYOUT ---
    :wxSizer.add(main_sizer, sidebar, flag: @wxEXPAND)
    :wxSizer.add(main_sizer, content_area, proportion: 1, flag: @wxEXPAND)

    :wxWindow.setSizer(main_panel, main_sizer)
    :wxFrame.connect(frame, :close_window)
    :wxFrame.show(frame)

    state = %{
      frame: frame,
      env: env,
      content_area: content_area,
      content_sizer: content_sizer,
      current_view_pid: nil,
      current_route: nil,
      btn_to_route: btn_to_route, # %{ReferenciaDoBotao => :home}
      route_to_btn: route_to_btn  # %{:home => ReferenciaDoBotao}
    }

    # Pega a primeira rota definida no router como tela inicial
    initial_route = List.first(Router.routes()).id
    {:ok, state, {:continue, {:navigate, initial_route}}}
  end

  # --- Gerador do Menu Dinâmico ---
  defp build_menu(parent_panel, sizer) do
    Enum.reduce(Router.routes(), {%{}, %{}}, fn route, {b2r, r2b} ->
      btn = :wxButton.new(parent_panel, -1, label: String.to_charlist(route.label))
      
      :wxButton.connect(btn, :command_button_clicked)
      :wxButton.connect(btn, :enter_window)
      :wxButton.connect(btn, :leave_window)

      :wxSizer.add(sizer, btn, flag: @wxEXPAND ||| @wxALL, border: 10)

      {Map.put(b2r, btn, route.id), Map.put(r2b, route.id, btn)}
    end)
  end

  # --- Motor de Roteamento ---

  @impl true
  def handle_continue({:navigate, route}, state) do
    new_state = load_view(route, state)
    {:noreply, new_state}
  end

  @impl true
  def handle_info({:navigate_to, route}, state) do
    new_state = load_view(route, state)
    {:noreply, new_state}
  end

  # Captura o clique nos botões dinâmicos usando o dicionário
  @impl true
  def handle_info({:wx, _, obj, _, {:wxCommand, :command_button_clicked, _, _, _}}, state) do
    route = Map.get(state.btn_to_route, obj)
    
    if route && route != state.current_route do
      new_state = load_view(route, state)
      {:noreply, new_state}
    else
      {:noreply, state}
    end
  end

  # Efeito Hover Dinâmico
  @impl true
  def handle_info({:wx, _, obj, _, event_tuple}, state) when is_tuple(event_tuple) and elem(event_tuple, 0) == :wxMouse do
    event_type = elem(event_tuple, 1)
    button_route = Map.get(state.btn_to_route, obj)

    if button_route && button_route != state.current_route do
      case event_type do
        :enter_window ->
          :wxButton.setBackgroundColour(obj, {100, 15, 30})
          :wxButton.setForegroundColour(obj, {255, 255, 255})
          :wxWindow.refresh(obj)

        :leave_window ->
          :wxButton.setBackgroundColour(obj, {74, 10, 24})
          :wxButton.setForegroundColour(obj, {220, 220, 220})
          :wxWindow.refresh(obj)
          
        _ -> :ok
      end
    end

    {:noreply, state}
  end

  @impl true
  def handle_info({:wx, _, _, _, {:wxClose, :close_window}}, state) do
    if state.current_view_pid && Process.alive?(state.current_view_pid) do
      GenServer.stop(state.current_view_pid)
    end

    :wxWindow.destroy(state.frame)
    {:stop, :normal, state}
  end

  @impl true
  def handle_info(_msg, state) do
    {:noreply, state}
  end

  # --- Lógica de Troca de Telas Limpa ---

  defp load_view(route, state) do
    state = %{state | current_route: route}
    update_button_styles(state)

    if state.current_view_pid do
      GenServer.stop(state.current_view_pid)
    end

    :wxWindow.freeze(state.content_area)
    :wxSizer.clear(state.content_sizer, delete_windows: true)

    # Delega a montagem para o Router
    new_view_pid =
      case Router.dispatch(route, state.content_area, state.env) do
        {:ok, view_pid, view_widget} ->
          :wxSizer.add(state.content_sizer, view_widget, proportion: 1, flag: @wxEXPAND ||| @wxALL, border: 20)
          view_pid

        {:error, _} ->
          # Tratar rota não encontrada graciosamente
          nil
      end

    :wxWindow.layout(state.content_area)
    :wxWindow.thaw(state.content_area)

    %{state | current_view_pid: new_view_pid}
  end

  # Atualiza os estilos iterando por todos os botões registrados
  defp update_button_styles(state) do
    font_btn = :wxFont.new(12, @wxFONTFAMILY_SWISS, @wxFONTSTYLE_NORMAL, @wxFONTWEIGHT_BOLD)

    Enum.each(state.route_to_btn, fn {route_id, btn_ref} ->
      if route_id == state.current_route do
        :wxButton.setBackgroundColour(btn_ref, {255, 255, 255})
        :wxButton.setForegroundColour(btn_ref, {74, 10, 24})
      else
        :wxButton.setBackgroundColour(btn_ref, {74, 10, 24})
        :wxButton.setForegroundColour(btn_ref, {220, 220, 220})
      end
      
      :wxButton.setFont(btn_ref, font_btn)
      :wxWindow.refresh(btn_ref)
    end)
  end
end
