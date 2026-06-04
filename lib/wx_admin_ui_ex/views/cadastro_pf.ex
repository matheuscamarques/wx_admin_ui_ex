defmodule WxAdminUiEx.Views.CadastroPf do
  @moduledoc """
  Tela de cadastro de PF organizada por abas.
  Refatorada para a nova arquitetura funcional/VDOM baseada em WxMaterial.Node.
  """
  use GenServer
  import Bitwise

  alias WxMaterial.Components.{
    Card,
    Text,
    Button,
    Row,
    Input,
    MaskedInput,
    Select,
    Notebook,
    ScrolledWindow,
    FieldWrapper,
    DatePicker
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

    # Inicializa o FormContext GenServer para controle de validações
    {:ok, form_pid} = WxMaterial.Components.FormContext.start_link(schema: build_form_schema())

    # Painel Principal
    panel = :wxPanel.new(parent)
    :wxWindow.setBackgroundColour(panel, {245, 245, 245})

    # Máscaras de CPF, Celular/Telefone e CEP
    cpf_mask_fn = fn text ->
      digits = String.replace(text, ~r/\D/, "") |> String.slice(0..10)
      case String.length(digits) do
        len when len <= 3 -> digits
        len when len <= 6 -> "#{String.slice(digits, 0..2)}.#{String.slice(digits, 3..5)}"
        len when len <= 9 ->
          "#{String.slice(digits, 0..2)}.#{String.slice(digits, 3..5)}.#{String.slice(digits, 6..8)}"
        _ ->
          "#{String.slice(digits, 0..2)}.#{String.slice(digits, 3..5)}.#{String.slice(digits, 6..8)}-#{String.slice(digits, 9..10)}"
      end
    end

    celular_mask_fn = fn text ->
      digits = String.replace(text, ~r/\D/, "") |> String.slice(0..10)
      case String.length(digits) do
        len when len <= 2 -> digits
        len when len <= 6 -> "(#{String.slice(digits, 0..1)}) #{String.slice(digits, 2..5)}"
        len when len <= 10 ->
          "(#{String.slice(digits, 0..1)}) #{String.slice(digits, 2..5)}-#{String.slice(digits, 6..9)}"
        _ ->
          "(#{String.slice(digits, 0..1)}) #{String.slice(digits, 2..6)}-#{String.slice(digits, 7..10)}"
      end
    end

    cep_mask_fn = fn text ->
      digits = String.replace(text, ~r/\D/, "") |> String.slice(0..7)
      case String.length(digits) do
        len when len <= 5 -> digits
        _ -> "#{String.slice(digits, 0..4)}-#{String.slice(digits, 5..7)}"
      end
    end

    # Definição funcional da tela de cadastro de abas (VDOM)
    vdom =
      Card.new([], [
          Text.new(content: "Preencha os dados nas abas abaixo para manter o cadastro organizado.", variant: :body),

          Notebook.new([proportion: 1], [
            # --- ABA 1: Dados Pessoais ---
            ScrolledWindow.new([tab_title: "Dados Pessoais"], [
              FieldWrapper.new([label: "Nome completo"], [
                Input.new(placeholder: "Nome completo", form_pid: form_pid, field_name: :nome_completo)
              ]),

              FieldWrapper.new([label: "Data de nascimento"], [
                DatePicker.new(ref: fn picker -> Process.put(:date_picker, picker) end)
              ]),

              FieldWrapper.new([label: "CPF"], [
                MaskedInput.new(placeholder: "CPF", mask_fn: cpf_mask_fn, form_pid: form_pid, field_name: :documento_cpf)
              ]),

              Row.new([], [
                FieldWrapper.new([label: "RG - número", proportion: 1], [
                  Input.new(placeholder: "RG", form_pid: form_pid, field_name: :rg_numero)
                ]),
                FieldWrapper.new([label: "Órgão expedidor", proportion: 1], [
                  Input.new(placeholder: "Órgão expedidor", form_pid: form_pid, field_name: :rg_orgao_expedidor)
                ]),
                FieldWrapper.new([label: "UF do RG", proportion: 1], [
                  Select.new(choices: state_choices(), form_pid: form_pid, field_name: :rg_uf)
                ])
              ]),

              Row.new([], [
                FieldWrapper.new([label: "Nacionalidade", proportion: 1], [
                  Select.new(choices: [{"Brasileira", "Brasileira"}, {"Estrangeira", "Estrangeira"}], form_pid: form_pid, field_name: :nacionalidade)
                ]),
                FieldWrapper.new([label: "Gênero / identidade de gênero", proportion: 1], [
                  Select.new(
                    choices: [
                      {"Feminino", "Feminino"},
                      {"Masculino", "Masculino"},
                      {"Não-binário", "Não-binário"},
                      {"Prefiro não informar", "Prefiro não informar"}
                    ],
                    form_pid: form_pid,
                    field_name: :genero_identidade
                  )
                ])
              ]),

              FieldWrapper.new([label: "Estado civil"], [
                Select.new(
                  choices: [
                    {"Solteiro", "Solteiro"},
                    {"Casado", "Casado"},
                    {"Divorciado", "Divorciado"},
                    {"Viúvo", "Viúvo"},
                    {"União estável", "União estável"}
                  ],
                  form_pid: form_pid,
                  field_name: :estado_civil
                )
              ]),

              FieldWrapper.new([label: "Nome da mãe"], [
                Input.new(placeholder: "Nome da mãe", form_pid: form_pid, field_name: :nome_mae)
              ])
            ]),

            # --- ABA 2: Contato ---
            ScrolledWindow.new([tab_title: "Contato"], [
              FieldWrapper.new([label: "E-mail principal"], [
                Input.new(placeholder: "nome@exemplo.com", form_pid: form_pid, field_name: :email_principal)
              ]),

              Row.new([], [
                FieldWrapper.new([label: "Telefone celular", proportion: 1], [
                  MaskedInput.new(placeholder: "Celular com DDD", mask_fn: celular_mask_fn, form_pid: form_pid, field_name: :celular)
                ]),
                FieldWrapper.new([label: "Telefone fixo", proportion: 1], [
                  MaskedInput.new(placeholder: "Telefone fixo", mask_fn: celular_mask_fn, form_pid: form_pid, field_name: :telefone_fixo)
                ])
              ]),

              FieldWrapper.new([label: "Redes sociais / link profissional"], [
                Input.new(placeholder: "LinkedIn, Instagram, site ou portfólio", form_pid: form_pid, field_name: :redes_profissionais)
              ])
            ]),

            # --- ABA 3: Endereço ---
            ScrolledWindow.new([tab_title: "Endereço"], [
              FieldWrapper.new([label: "CEP"], [
                MaskedInput.new(placeholder: "00000-000", mask_fn: cep_mask_fn, form_pid: form_pid, field_name: :cep)
              ]),

              FieldWrapper.new([label: "Logradouro"], [
                Input.new(placeholder: "Rua, avenida, travessa...", form_pid: form_pid, field_name: :logradouro)
              ]),

              Row.new([], [
                FieldWrapper.new([label: "Número", proportion: 1], [
                  Input.new(placeholder: "Número", form_pid: form_pid, field_name: :numero)
                ]),
                FieldWrapper.new([label: "Complemento", proportion: 1], [
                  Input.new(placeholder: "Apartamento, bloco, fundos", form_pid: form_pid, field_name: :complemento)
                ])
              ]),

              Row.new([], [
                FieldWrapper.new([label: "Bairro", proportion: 1], [
                  Input.new(placeholder: "Bairro", form_pid: form_pid, field_name: :bairro)
                ]),
                FieldWrapper.new([label: "Cidade", proportion: 1], [
                  Input.new(placeholder: "Cidade", form_pid: form_pid, field_name: :cidade)
                ])
              ]),

              Row.new([], [
                FieldWrapper.new([label: "Estado (UF)", proportion: 1], [
                  Select.new(choices: state_choices(), form_pid: form_pid, field_name: :estado_uf)
                ])
              ])
            ]),

            # --- ABA 4: Profissional ---
            ScrolledWindow.new([tab_title: "Profissional"], [
              FieldWrapper.new([label: "Ocupação / profissão"], [
                Input.new(placeholder: "Ocupação / profissão", form_pid: form_pid, field_name: :ocupacao)
              ]),

              FieldWrapper.new([label: "Empresa / instituição"], [
                Input.new(placeholder: "Empresa ou instituição", form_pid: form_pid, field_name: :empresa)
              ]),

              FieldWrapper.new([label: "Renda mensal estimada"], [
                Select.new(
                  choices: [
                    {"Até R$ 2.000", "Até R$ 2.000"},
                    {"De R$ 2.001 a R$ 5.000", "De R$ 2.001 a R$ 5.000"},
                    {"De R$ 5.001 a R$ 10.000", "De R$ 5.001 a R$ 10.000"},
                    {"Acima de R$ 10.000", "Acima de R$ 10.000"},
                    {"Prefiro não informar", "Prefiro não informar"}
                  ],
                  form_pid: form_pid,
                  field_name: :renda_mensal_estimada
                )
              ])
            ])
          ]),

          Button.new(
            label: "Salvar cadastro",
            on_click: fn ->
              sync_date_fields(form_pid)
              form_state = WxMaterial.Components.FormContext.validate_all(form_pid)

              if form_state.valid? do
                send(self(), {:submit_form, form_state.data})
              else
                send(self(), {:form_errors, form_state.errors})
              end
            end
          )
        ])

    # Monta todo o layout declarativo de uma vez
    root_widget = WxMaterial.UI.mount(vdom, parent: panel, wx_env: wx_env)

    # Sizer para o painel principal
    main_sizer = :wxBoxSizer.new(@wxVERTICAL)
    :wxSizer.add(main_sizer, root_widget, proportion: 1, flag: @wxEXPAND ||| @wxALL, border: 20)

    :wxWindow.setSizer(panel, main_sizer)
    :wxWindow.layout(panel)

    state = %{
      widget: panel,
      form_pid: form_pid
    }

    {:ok, state}
  end

  @impl true
  def handle_call(:get_widget, _from, state) do
    {:reply, state.widget, state}
  end

  # --- Eventos de Roteamento ---

  @impl true
  def handle_info({:submit_form, dados}, state) do
    IO.puts("\n=== FORMULÁRIO ENVIADO COM SUCESSO ===")
    IO.inspect(dados, label: "Payload Válido")
    IO.puts("======================================\n")
    {:noreply, state}
  end

  @impl true
  def handle_info({:form_errors, erros}, state) do
    IO.puts("\n[!] TENTATIVA DE ENVIO COM ERROS:")
    IO.inspect(erros, label: "Campos Inválidos")
    IO.puts("--------------------------------------\n")
    {:noreply, state}
  end

  # Direciona cliques, focos, inputs e hooks do C++
  @impl true
  def handle_info({:wx, _, _, _, _} = raw_event, state) do
    WxMaterial.UI.dispatch_event(raw_event)
    {:noreply, state}
  end

  # Direciona validações do FormContext
  @impl true
  def handle_info({:field_notification, widget, message}, state) do
    WxMaterial.UI.dispatch_field_notification(widget, message)
    {:noreply, state}
  end

  def handle_info(_msg, state) do
    {:noreply, state}
  end

  @impl true
  def terminate(_reason, state) do
    if is_map(state) and Map.has_key?(state, :form_pid) do
      try do
        GenServer.stop(state.form_pid)
      catch
        :exit, _ -> :ok
      end
    end
    :ok
  end

  # --- Helpers e Mapeamento de Estados ---

  defp build_form_schema do
    %{
      nome_completo: [&WxMaterial.Validators.required/1],
      data_nascimento: [&WxMaterial.Validators.required/1],
      documento_cpf: [&WxMaterial.Validators.required/1, &WxMaterial.Validators.valid_cpf/1],
      rg_numero: [&WxMaterial.Validators.required/1],
      rg_orgao_expedidor: [&WxMaterial.Validators.required/1],
      rg_uf: [&WxMaterial.Validators.required/1],
      nacionalidade: [&WxMaterial.Validators.required/1],
      genero_identidade: [],
      estado_civil: [&WxMaterial.Validators.required/1],
      nome_mae: [&WxMaterial.Validators.required/1],
      email_principal: [&WxMaterial.Validators.required/1, &WxMaterial.Validators.email/1],
      celular: [&WxMaterial.Validators.required/1, &WxMaterial.Validators.valid_phone/1],
      telefone_fixo: [&WxMaterial.Validators.valid_phone/1],
      redes_profissionais: [],
      cep: [&WxMaterial.Validators.required/1],
      logradouro: [&WxMaterial.Validators.required/1],
      numero: [&WxMaterial.Validators.required/1],
      complemento: [],
      bairro: [&WxMaterial.Validators.required/1],
      cidade: [&WxMaterial.Validators.required/1],
      estado_uf: [&WxMaterial.Validators.required/1],
      ocupacao: [],
      empresa: [],
      renda_mensal_estimada: []
    }
  end

  defp sync_date_fields(form_pid) do
    case Process.get(:date_picker) do
      nil ->
        :ok

      date_picker ->
        case :wxDatePickerCtrl.getValue(date_picker) do
          {{year, month, day}, _time} ->
            formatted_date =
              :io_lib.format("~4..0B-~2..0B-~2..0B", [year, month, day])
              |> List.to_string()

            WxMaterial.Components.FormContext.put_field(form_pid, :data_nascimento, formatted_date)

          _ ->
            WxMaterial.Components.FormContext.put_field(form_pid, :data_nascimento, "")
        end
    end
  end

  defp state_choices do
    [
      {"Acre", "AC"},
      {"Alagoas", "AL"},
      {"Amapá", "AP"},
      {"Amazonas", "AM"},
      {"Bahia", "BA"},
      {"Ceará", "CE"},
      {"Distrito Federal", "DF"},
      {"Espírito Santo", "ES"},
      {"Goiás", "GO"},
      {"Maranhão", "MA"},
      {"Mato Grosso", "MT"},
      {"Mato Grosso do Sul", "MS"},
      {"Minas Gerais", "MG"},
      {"Pará", "PA"},
      {"Paraíba", "PB"},
      {"Paraná", "PR"},
      {"Pernambuco", "PE"},
      {"Piauí", "PI"},
      {"Rio de Janeiro", "RJ"},
      {"Rio Grande do Norte", "RN"},
      {"Rio Grande do Sul", "RS"},
      {"Rondônia", "RO"},
      {"Roraima", "RR"},
      {"Santa Catarina", "SC"},
      {"São Paulo", "SP"},
      {"Sergipe", "SE"},
      {"Tocantins", "TO"}
    ]
  end
end
