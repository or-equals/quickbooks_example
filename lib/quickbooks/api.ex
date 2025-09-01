defmodule TemboCpas.Quickbooks.Api do
  use Tesla
  import Quickbooks.{ApiEncoders,ApiParsers}
  alias Quickbooks.{Client,AuthClient}
  alias Quickbooks.Companies

  def handle_response(response, caller, args \\ nil) do
    case response.status do
      200 -> handle_successful_response(response)
      400 -> handle_unsuccessful_response(response)
      401 -> retry(caller, args)
      403 -> {:error, :forbidden}
    end
  end

  defp retry(caller, args) do
    AuthClient.refresh_access_token()
    if args do
      caller.(args)
    else
      caller.()
    end
  end

  defp handle_successful_response(%Tesla.Env{body: body}) do
    case body do
      %{"QueryResponse" => %{"Account" => accounts}} -> %{id: List.first(accounts)["Id"]}
      %{"QueryResponse" => %{"Class" => classes}} -> Enum.map(classes, &(parse_class/1))
      %{"QueryResponse" => %{"Customer" => customers}} -> Enum.map(customers, &(parse_contact/1))
      %{"QueryResponse" => %{"Department" => departments}} -> Enum.map(departments, &(parse_department/1))
      %{"QueryResponse" => %{"Item" => item_data = [_|_]}} -> Enum.map(item_data, &(parse_item/1))
      %{"QueryResponse" => %{"PaymentMethod" => payment_methods}} -> Enum.map(payment_methods, &(parse_payment_method/1))
      %{"QueryResponse" => %{"TaxRate" => tax_rates}} -> Enum.map(tax_rates, &(parse_tax_rate/1))
      %{"QueryResponse" => %{"TaxCode" => tax_codes}} -> Enum.map(tax_codes, &(parse_tax_code/1))
      %{"QueryResponse" => %{"Invoice" => invoices}} -> Enum.map(invoices, &(&1))
      %{"Item" => item_data} -> {:ok, parse_item(item_data)}
      %{"Customer" => customer} -> {:ok, parse_contact(customer)}
      %{"Invoice" => invoice} -> {:ok, invoice}
      %{"Payment" => payment} -> {:ok, payment}
      %{"PaymentMethod" => payment_method} -> {:ok, parse_payment_method(payment_method)}
      %{"Preferences" => %{"SalesFormsPrefs" => %{"CustomField" => fields}} = _preferences_map} ->
        parse_custom_fields(fields)
      %{"CreditMemo" => credit_memo} -> {:ok, credit_memo}
      _ -> [] # we have some code dependent on this empty list, like update_invoice in the InvoicePaymentWorker - I would like a better pattern though
    end
  end

  defp handle_unsuccessful_response(response) do
    %Tesla.Env{body: %{"Fault" => %{"Error" => [%{"Detail" => message} | _]}}} = response
    IO.inspect(response, label: "RESPONSE")
    {:error, message}
  end

  def query_pipe(query) do
    query
    |> URI.encode_query()
    |> Client.query()
  end

  def get_classes do
    %{"query" => "SELECT * FROM Class"}
    |> query_pipe()
    |> handle_response(&get_classes/0)
  end

  def get_items do
    %{"query" => "SELECT * FROM Item"}
    |> query_pipe()
    |> handle_response(&get_items/0)
  end

  def get_item(item_name) do
    case String.split(item_name, ":") do
      [first, second] ->
        {:ok, parent_item} = get_or_create_exact_item(first)
        %{"query" => "SELECT * FROM Item WHERE Name like '%#{second}%' AND ParentRef = '#{parent_item.item_id}'"}
        |> query_pipe()
        |> handle_response(&get_item/1, item_name)

      [_first, second, third] ->
        {:ok, parent_item} = get_or_create_exact_item(second)
        %{"query" => "SELECT * FROM Item WHERE Name like '%#{third}%' AND ParentRef = '#{parent_item.item_id}'"}
        |> query_pipe()
        |> handle_response(&get_item/1, item_name)
      _ ->
        %{"query" => "SELECT * FROM Item WHERE Name like '%#{item_name}%'"}
        |> query_pipe()
        |> handle_response(&get_item/1, item_name)
    end
  end

  def get_exact_item(item_name) do
    %{"query" => "SELECT * FROM Item WHERE Name = '#{item_name}'"}
    |> query_pipe()
    |> handle_response(&get_item/1, item_name)
  end

  def get_invoice(invoice_id) do
    %{"query" => "SELECT * FROM Invoice WHERE id = '#{invoice_id}'"}
    |> query_pipe()
    |> handle_response(&get_invoice/1, invoice_id)
  end

  def get_departments do
    %{"query" => "SELECT * FROM Department"}
    |> query_pipe()
    |> handle_response(&get_departments/0)
  end

  def get_payment_methods do
    %{"query" => "SELECT * FROM PaymentMethod"}
    |> query_pipe()
    |> handle_response(&get_payment_methods/0)
  end

  def get_tax_codes do
    %{"query" => "SELECT * FROM TaxCode"}
    |> query_pipe()
    |> handle_response(&get_tax_codes/0)
  end

  def get_tax_rates do
    %{"query" => "SELECT * FROM TaxRate"}
    |> query_pipe()
    |> handle_response(&get_tax_rates/0)
  end

  def get_tax_agency do
    %{"query" => "SELECT * FROM TaxAgency"}
    |> query_pipe()
    |> handle_response(&get_tax_rates/0)
  end

  def get_sales_account do
    %{"query" => "SELECT * FROM Account WHERE Name LIKE '%sale%'"}
    |> query_pipe()
    |> handle_response(&get_sales_account/0)
  end

  def get_contacts(nil), do: get_contacts("")
  def get_contacts(search_term) do
    %{"query" => "SELECT * FROM Customer WHERE DisplayName LIKE '%#{escape_special_characters(search_term)}%'"}
    |> query_pipe()
    |> handle_response(&get_contacts/1, search_term)
  end

  def escape_special_characters(search_term) do
    search_term
    |> String.replace("‘", "")
    |> String.replace("’", "")
    |> String.replace("'", "")
  end

  def create_contact(params) do
    params
    |> encode_query_params_post()
    |> Client.create_contact()
    |> handle_response(&create_contact/1, params)
  end

  def create_item(name) do
    %{id: account_id} = get_sales_account()
    case String.split(name, ":") do
      [first, second] ->
        {:ok, parent_item} = get_or_create_exact_item(first)
        %{name: second, sales_account_id: account_id, parent_id: parent_item.item_id}

      [_first, second, third] ->
        {:ok, parent_item} = get_or_create_exact_item(second)
        %{name: third, sales_account_id: account_id, parent_id: parent_item.item_id}

      _ ->
        %{name: name, sales_account_id: account_id}
    end
    |> encode_item_query_params()
    |> Client.create_item()
    |> handle_response(&create_item/1, name)
    |> dbg()
  end

  def get_or_create_item(name) do
    case get_item(name) do
      [result] -> {:ok, result}
      [] -> create_item(name)
      [_h | _t] -> get_or_create_exact_item(name) # multiple matches, so be more precise
    end
  end

  def get_or_create_exact_item(name) do
    case get_exact_item(name) do
      [result] -> {:ok, result}
      [] -> create_item(name)
      # If there are multiple exact matches, return the first one
      [h | _t] -> {:ok, h}
    end
  end

  def get_custom_fields() do
    Client.get_account_preferences()
    |> handle_response(&get_custom_fields/0)
  end

  def create_invoice_payment(args) do
    args
    |> encode_query_params_post_payment()
    |> Client.create_invoice_payment()
    |> handle_response(&create_invoice_payment/1, args)
  end

  def create_credit_note(args) do
    args
    |> encode_query_params_post_credit_note()
    |> Client.create_credit_note()
    |> handle_response(&create_credit_note/1, args)
  end

  def create_invoice(args) do
    args
    |> encode_query_params_post_invoice()
    |> Client.create_invoice()
    |> handle_response(&create_invoice/1, args)
  end

  def update_invoice(args) do
    args
    |> encode_query_params_update_invoice()
    |> Client.update_invoice()
    |> handle_response(&create_invoice/1, args)
  end

  def void_invoice(args) do
    args
    |> encode_query_params_void_invoice()
    |> Client.void_invoice()
    |> handle_response(&void_invoice/1, args)
  end

  def create_payment_method(payment_method) do
    payment_method
    |> encode_query_params_post_payment_method()
    |> Client.create_payment_method()
    |> handle_response(&create_payment_method/1, payment_method)
  end
end
