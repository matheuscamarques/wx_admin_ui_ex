defmodule WxMaterial.Components.FormContext do
  @moduledoc """
  Agregador de estado e motor de validação para formulários.
  Mantém o estado dos campos, executa validações puras e notifica os componentes visuais (Pub/Sub).
  """
  use GenServer

  # --- API Pública ---

  def start_link(opts) do
    GenServer.start_link(__MODULE__, opts)
  end

  @doc "Atualiza o valor de um campo e engatilha a validação."
  def update_field(form_pid, field_name, value) do
    GenServer.cast(form_pid, {:update_field, field_name, value})
  end

  @doc "Atualiza o valor de um campo de forma síncrona."
  def put_field(form_pid, field_name, value) do
    GenServer.call(form_pid, {:put_field, field_name, value})
  end

  @doc "Retorna o estado consolidado (dados, erros e se é válido)."
  def get_state(form_pid) do
    GenServer.call(form_pid, :get_state)
  end

  @doc "Registra o PID de um componente visual para receber atualizações de erro."
  def register_field(form_pid, field_name, field_pid) do
    GenServer.cast(form_pid, {:register, field_name, field_pid})
  end

  @doc """
  Força a validação de todos os campos do schema (útil para o submit).
  Retorna o estado atualizado e avisa a interface visual.
  """
  def validate_all(form_pid) do
    GenServer.call(form_pid, :validate_all)
  end

  # --- Callbacks ---

  @impl true
  def init(opts) do
    schema = Keyword.get(opts, :schema, %{})

    {:ok,
     %{
       data: %{},
       errors: %{},
       schema: schema,
       registry: %{}
     }}
  end

  @impl true
  def handle_cast({:register, field_name, field_pid}, state) do
    new_registry = Map.put(state.registry, field_name, field_pid)
    {:noreply, %{state | registry: new_registry}}
  end

  @impl true
  def handle_cast({:update_field, field_name, value}, state) do
    {:noreply, apply_field_update(state, field_name, value)}
  end

  @impl true
  def handle_call({:put_field, field_name, value}, _from, state) do
    {:reply, :ok, apply_field_update(state, field_name, value)}
  end

  @impl true
  def handle_call(:get_state, _from, state) do
    is_valid = Enum.empty?(state.errors)
    {:reply, %{data: state.data, errors: state.errors, valid?: is_valid}, state}
  end

  @impl true
  def handle_call(:validate_all, _from, state) do
    # Varre todos os campos definidos no schema do formulário
    new_errors =
      Enum.reduce(state.schema, state.errors, fn {field_name, validators}, acc_errors ->
        # Pega o valor digitado ou assume string vazia se o campo nunca foi tocado
        value = Map.get(state.data, field_name, "")
        field_pid = Map.get(state.registry, field_name)

        case run_validators(value, validators) do
          :ok ->
            if field_pid, do: notify_field(field_pid, :clear_error)
            Map.delete(acc_errors, field_name)

          {:error, msg} ->
            if field_pid, do: notify_field(field_pid, {:set_error, msg})
            Map.put(acc_errors, field_name, msg)
        end
      end)

    new_state = %{state | errors: new_errors}
    is_valid = Enum.empty?(new_errors)

    {:reply, %{data: new_state.data, errors: new_errors, valid?: is_valid}, new_state}
  end

  # --- Motor Interno de Validação ---

  defp run_validators(_value, []), do: :ok

  defp run_validators(value, validators) do
    Enum.reduce_while(validators, :ok, fn validator_fn, _acc ->
      case validator_fn.(value) do
        :ok -> {:cont, :ok}
        {:error, msg} -> {:halt, {:error, msg}}
      end
    end)
  end

  defp apply_field_update(state, field_name, value) do
    new_data = Map.put(state.data, field_name, value)
    validators = Map.get(state.schema, field_name, [])
    field_pid = Map.get(state.registry, field_name)

    new_errors =
      case run_validators(value, validators) do
        :ok ->
          if field_pid, do: notify_field(field_pid, :clear_error)
          Map.delete(state.errors, field_name)

        {:error, msg} ->
          if field_pid, do: notify_field(field_pid, {:set_error, msg})
          Map.put(state.errors, field_name, msg)
      end

    %{state | data: new_data, errors: new_errors}
  end

  defp notify_field(field_pid, msg) do
    case field_pid do
      {pid, widget} when is_pid(pid) ->
        send(pid, {:field_notification, widget, msg})
      pid when is_pid(pid) ->
        send(pid, msg)
      _ ->
        :ok
    end
  end
end
