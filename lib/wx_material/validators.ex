defmodule WxMaterial.Validators do
  @moduledoc """
  Coleção de funções puras para validação de dados.

  Seguindo a arquitetura funcional, cada validador simples recebe um valor
  e retorna `:ok` ou `{:error, "mensagem"}`.
  Validadores parametrizados (como `min_length/1`) atuam como fábricas (Higher-Order Functions)
  e retornam a função de validação final.
  """

  @doc """
  Garante que o campo foi preenchido e não contém apenas espaços em branco.
  """
  def required(value) do
    str_value = to_string(value) |> String.trim()

    if str_value == "" do
      {:error, "Este campo é obrigatório"}
    else
      :ok
    end
  end

  @doc """
  Ensures a boolean field was accepted.
  """
  def accepted(value) do
    case value do
      true ->
        :ok

      "true" ->
        :ok

      1 ->
        :ok

      "1" ->
        :ok

      _ ->
        {:error, "This field must be accepted"}
    end
  end

  @doc """
  Garante que a string tenha um tamanho mínimo.
  """
  def min_length(min) do
    fn value ->
      if String.length(to_string(value)) >= min do
        :ok
      else
        {:error, "Deve ter no mínimo #{min} caracteres"}
      end
    end
  end

  @doc """
  Garante que a string não ultrapasse um tamanho máximo.
  """
  def max_length(max) do
    fn value ->
      if String.length(to_string(value)) <= max do
        :ok
      else
        {:error, "Deve ter no máximo #{max} caracteres"}
      end
    end
  end

  @doc """
  Validação básica de estrutura de E-mail usando Regex.
  """
  def email(value) do
    str_value = to_string(value) |> String.trim()

    # Se estiver vazio, deixamos passar (quem barra o vazio é o validador `required`)
    if str_value == "" do
      :ok
    else
      if Regex.match?(~r/^[^\s]+@[^\s]+\.[^\s]+$/, str_value) do
        :ok
      else
        {:error, "Formato de e-mail inválido"}
      end
    end
  end

  @doc """
  Valida o tamanho e a estrutura base de um CPF.
  """
  def valid_cpf(value) do
    clean_cpf = String.replace(to_string(value), ~r/\D/, "")

    cond do
      # Se estiver vazio, deixamos passar para não conflitar com o `required`
      clean_cpf == "" ->
        :ok

      # Checa se tem exatamente 11 números
      String.length(clean_cpf) != 11 ->
        {:error, "O CPF deve conter exatamente 11 números"}

      # Bloqueia CPFs com todos os números iguais (ex: 111.111.111-11),
      # que passam no teste de tamanho mas são estruturalmente inválidos
      String.match?(clean_cpf, ~r/^(\d)\1{10}$/) ->
        {:error, "CPF inválido"}

      true ->
        # Aqui a estrutura base passou. Em um sistema em produção,
        # você pode plugar a matemática exata dos dois dígitos verificadores.
        :ok
    end
  end

  @doc """
  Valida um telefone brasileiro com 10 ou 11 dígitos.
  """
  def valid_phone(value) do
    clean_phone = String.replace(to_string(value), ~r/\D/, "")

    cond do
      clean_phone == "" ->
        :ok

      String.length(clean_phone) in [10, 11] ->
        :ok

      true ->
        {:error, "O telefone deve conter 10 ou 11 números"}
    end
  end
end
