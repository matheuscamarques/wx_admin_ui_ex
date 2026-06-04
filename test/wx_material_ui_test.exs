defmodule WxMaterial.UITest do
  use ExUnit.Case, async: true

  alias WxMaterial.Node
  alias WxMaterial.Components.{Card, Text, Button, Row}
  alias WxMaterial.Validators

  test "Node creation is pure and returns the correct struct" do
    button_node = Button.new(label: "Confirmar", on_click: fn -> :ok end)
    assert %Node{module: WxMaterial.Components.Button, props: props, children: []} = button_node
    assert props.label == "Confirmar"
    assert is_function(props.on_click, 0)
  end

  test "Nested VDOM tree structure matches specifications" do
    tree =
      Card.new([border: 10], [
        Text.new(content: "Título Principal", variant: :headline),
        Row.new([], [
          Button.new(label: "Sim"),
          Button.new(label: "Não")
        ])
      ])

    assert %Node{module: Card, props: %{border: 10}, children: children} = tree
    assert length(children) == 2

    [headline, row] = children
    assert %Node{module: Text, props: %{content: "Título Principal", variant: :headline}} = headline
    assert %Node{module: Row, children: [btn1, btn2]} = row
    assert %Node{module: Button, props: %{label: "Sim"}} = btn1
    assert %Node{module: Button, props: %{label: "Não"}} = btn2
  end

  test "Required validator returns :ok on valid inputs and {:error, msg} on invalid/empty" do
    assert Validators.required("João Silva") == :ok
    assert {:error, "Este campo é obrigatório"} = Validators.required("")
    assert {:error, "Este campo é obrigatório"} = Validators.required("   ")
  end

  test "CPF validator correctly handles valid and invalid CPFs" do
    assert Validators.valid_cpf("123.456.789-00") == :ok
    assert {:error, "O CPF deve conter exatamente 11 números"} = Validators.valid_cpf("123")
    assert {:error, "CPF inválido"} = Validators.valid_cpf("111.111.111-11")
  end

  test "Autocomplete Node creation holds properties correctly" do
    filter_fn = fn _text, choice -> choice == "A" end
    display_with = fn val -> val.name end

    node = WxMaterial.Components.Autocomplete.new(
      choices: ["A", "B", "C"],
      filter_fn: filter_fn,
      display_with: display_with,
      require_selection: true,
      auto_active_first_option: true
    )

    assert %Node{module: WxMaterial.Components.Autocomplete, props: props} = node
    assert props.choices == ["A", "B", "C"]
    assert props.filter_fn == filter_fn
    assert props.display_with == display_with
    assert props.require_selection == true
    assert props.auto_active_first_option == true
  end

  test "Badge Node creation holds properties correctly" do
    child = Text.new(content: "Test")
    node = WxMaterial.Components.Badge.new([
      content: "10",
      position: :above_before,
      overlap: false,
      size: :large,
      hidden: true,
      color: {255, 0, 0}
    ], [child])

    assert %Node{module: WxMaterial.Components.Badge, props: props, children: [child_node]} = node
    assert child_node == child
    assert props.content == "10"
    assert props.position == :above_before
    assert props.overlap == false
    assert props.size == :large
    assert props.hidden == true
    assert props.color == {255, 0, 0}
  end

  test "BottomSheet Ref struct and process dictionary helpers" do
    ref = %WxMaterial.Components.BottomSheet.Ref{
      frame: :fake_frame,
      parent_frame: :fake_parent_frame,
      previous_focus: :fake_focus,
      on_dismiss: fn res -> send(self(), {:dismissed, res}) end
    }

    Process.put(:mat_bottom_sheet_ref, ref)
    Process.put(:mat_bottom_sheet_data, "hello data")

    assert WxMaterial.Components.BottomSheet.get_data() == "hello data"
    
    # Clean up
    Process.delete(:mat_bottom_sheet_ref)
    Process.delete(:mat_bottom_sheet_data)
  end

  test "Button Node creation holds properties correctly" do
    node = WxMaterial.Components.Button.new(
      label: "Click Me",
      appearance: :outlined,
      variant: :matFab,
      icon_before: "➕",
      icon_after: "➡️",
      disabled_interactive: true,
      show_progress: true
    )

    assert %Node{module: WxMaterial.Components.Button, props: props} = node
    assert props.label == "Click Me"
    assert props.appearance == :outlined
    assert props.variant == :matFab
    assert props.icon_before == "➕"
    assert props.icon_after == "➡️"
    assert props.disabled_interactive == true
    assert props.show_progress == true
  end

  test "ButtonToggle and ButtonToggleGroup Node creation holds properties correctly" do
    toggle = WxMaterial.Components.ButtonToggle.new(value: "bold", label: "Negrito", selected: true)
    group = WxMaterial.Components.ButtonToggleGroup.new([
      multiple: true,
      vertical: true
    ], [toggle])

    assert %Node{module: WxMaterial.Components.ButtonToggleGroup, props: props, children: [child]} = group
    assert child == toggle
    assert props.multiple == true
    assert props.vertical == true

    assert %Node{module: WxMaterial.Components.ButtonToggle, props: toggle_props} = toggle
    assert toggle_props.value == "bold"
    assert toggle_props.label == "Negrito"
    assert toggle_props.selected == true
  end

  test "Rich Card Node creation holds properties correctly" do
    title = WxMaterial.Components.CardTitle.new(content: "Title")
    subtitle = WxMaterial.Components.CardSubtitle.new(content: "Subtitle")
    avatar = WxMaterial.Components.CardAvatar.new(content: "Avatar")
    header = WxMaterial.Components.CardHeader.new([], [avatar, title, subtitle])
    content = WxMaterial.Components.CardContent.new([], [Text.new(content: "Body")])
    actions = WxMaterial.Components.CardActions.new([align: :end], [Button.new(label: "Btn")])
    footer = WxMaterial.Components.CardFooter.new([], [Text.new(content: "Footer")])
    image = WxMaterial.Components.CardImage.new(description: "Desc")

    card = WxMaterial.Components.Card.new([], [header, image, content, actions, footer])

    assert %Node{module: WxMaterial.Components.Card, children: children} = card
    assert length(children) == 5

    [h_node, img_node, c_node, a_node, f_node] = children
    assert %Node{module: WxMaterial.Components.CardHeader, children: header_children} = h_node
    assert length(header_children) == 3
    assert %Node{module: WxMaterial.Components.CardImage, props: %{description: "Desc"}} = img_node
    assert %Node{module: WxMaterial.Components.CardContent} = c_node
    assert %Node{module: WxMaterial.Components.CardActions, props: %{align: :end}} = a_node
    assert %Node{module: WxMaterial.Components.CardFooter} = f_node
  end

  test "dispatch_field_notification does not crash on fake or null widgets" do
    assert :ok == WxMaterial.UI.dispatch_field_notification(nil, :clear_error)
    assert :ok == WxMaterial.UI.dispatch_field_notification(nil, {:set_error, "Erro"})

    fake_widget = {:wx_ref, 99999, :wxTextCtrl, []}
    assert :ok == WxMaterial.UI.dispatch_field_notification(fake_widget, :clear_error)
    assert :ok == WxMaterial.UI.dispatch_field_notification(fake_widget, {:set_error, "Erro"})
  end

  test "Divider Node creation holds properties correctly" do
    node = WxMaterial.Components.Divider.new(vertical: true, inset: true)
    assert %Node{module: WxMaterial.Components.Divider, props: props} = node
    assert props.vertical == true
    assert props.inset == true
  end

  test "Accordion and ExpansionPanel Node structures match specifications" do
    title = WxMaterial.Components.PanelTitle.new(content: "Title")
    desc = WxMaterial.Components.PanelDescription.new(content: "Desc")
    header = WxMaterial.Components.ExpansionPanelHeader.new([hide_toggle: true], [title, desc])
    action = WxMaterial.Components.ActionRow.new([align: :center])

    panel = WxMaterial.Components.ExpansionPanel.new([expanded: true, disabled: false], [header, action])
    accordion = WxMaterial.Components.Accordion.new([multi: false], [panel])

    assert %Node{module: WxMaterial.Components.Accordion, props: %{multi: false}, children: [panel_node]} = accordion
    assert %Node{module: WxMaterial.Components.ExpansionPanel, props: panel_props, children: children} = panel_node
    assert panel_props.expanded == true
    assert panel_props.disabled == false
    assert length(children) == 2

    [header_node, action_node] = children
    assert %Node{module: WxMaterial.Components.ExpansionPanelHeader, props: %{hide_toggle: true}} = header_node
    assert %Node{module: WxMaterial.Components.ActionRow, props: %{align: :center}} = action_node
  end

  test "Dialog, Title, Content and Actions Node structures match specifications" do
    title = WxMaterial.Components.DialogTitle.new(content: "Title")
    content = WxMaterial.Components.DialogContent.new()
    actions = WxMaterial.Components.DialogActions.new(align: :end)

    # Note that WxMaterial.Components.Dialog.open is a service method, so we test the structure of Content/Title/Actions nodes
    assert %Node{module: WxMaterial.Components.DialogTitle, props: %{content: "Title"}} = title
    assert %Node{module: WxMaterial.Components.DialogContent} = content
    assert %Node{module: WxMaterial.Components.DialogActions, props: %{align: :end}} = actions
  end
end
