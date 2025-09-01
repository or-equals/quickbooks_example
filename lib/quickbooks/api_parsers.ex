defmodule Quickbooks.ApiParsers do
  def parse_contact(contact) do
    %{
      billing_address: parse_billing_address(contact),
      display_name: contact["DisplayName"],
      family_name: contact["FamilyName"],
      given_name: contact["GivenName"],
      id: contact["Id"],
    }
  end

  def parse_billing_address(contact) do
    if Map.has_key?(contact, "BillAddr") do
      %{
        address: contact["BillAddr"]["Line1"],
        city: contact["BillAddr"]["City"],
        state: contact["BillAddr"]["CountrySubDivisionCode"],
        zip_code: contact["BillAddr"]["PostalCode"]
      }
    else
      nil
    end
  end

  def parse_item(item) do
    %{
      name: String.downcase(item["Name"]),
      description: item["Description"],
      item_id: item["Id"],
      unit_price: item["UnitPrice"],
      type: item["Type"],
      income_account_ref_name: item["IncomeAccountRef"]["name"],
      income_account_ref_value: item["IncomeAccountRef"]["value"]
    }
  end

  def parse_department(%{"Name" => name, "Id" => id}) do
    %{
      name: String.downcase(name),
      quickbooks_id: id
    }
  end

  def parse_class(%{"Name" => name, "Id" => id}) do
    %{
      name: name,
      quickbooks_id: id
    }
  end

  def parse_payment_method(payment_method) do
    %{
      name: payment_method["Name"],
      active: payment_method["Active"],
      type: payment_method["Type"],
      method_id: payment_method["Id"]
    }
  end

  def parse_tax_rate(tax_rate) do
    %{
      name: tax_rate["Name"],
      description: tax_rate["Description"],
      active: tax_rate["Active"],
      rate_value: tax_rate["RateValue"],
      special_tax_type: tax_rate["SpecialTaxType"],
      id: tax_rate["Id"]
    }
  end

  def parse_tax_code(tax_code) do
    %{
      name: tax_code["Name"],
      description: tax_code["Description"],
      taxable: tax_code["Taxable"],
      tax_group: tax_code["TaxGroup"],
      id: tax_code["Id"]
    }
  end

  # QBO preferences returns array with two CustomField objects. The list of items with a BooleanType property is what we reference.
  # see https://developer.intuit.com/app/developer/qbo/docs/workflows/create-custom-fields#read-custom-fields
  def parse_custom_fields(_fields = []), do: []
  def parse_custom_fields( [%{"CustomField" => structure}, %{"CustomField" => values}] = _fields = [_|_]) do
    names_map = Enum.reduce(values, %{}, &map_definition_id_to_name/2)
    Enum.reduce(structure, [], reduction_cb(names_map))
  end
  def parse_custom_fields(_fields), do: []

  defp map_definition_id_to_name(%{"Name" => name, "StringValue" => value}, memo) do
    Map.put(memo, String.slice(name, -1..-1), value)
  end

  defp reduction_cb(names_map) do
    fn(%{"BooleanValue" => val, "Name" => name}, memo) ->
      if !!val do
        definition_id = String.slice(name, -1..-1)
        field_name = names_map[definition_id]
        [%{definition_id: definition_id, name: field_name }| memo]
      else
        memo
      end
    end
  end
end