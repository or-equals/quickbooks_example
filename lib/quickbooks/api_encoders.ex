defmodule Quickbooks.ApiEncoders do
  alias Quickbooks.{Api,File}

  @special_property_custom_field "Location"

  defmodule SalesItemLineDetail do
    @derive Jason.Encoder
    defstruct [:ItemRef, :ClassRef, :Qty, :TaxCodeRef]
  end

  defmodule ItemRef do
    @derive Jason.Encoder
    defstruct [:value]
  end

  defmodule TaxCodeRef do
    @derive Jason.Encoder
    defstruct [:value]
  end

  defmodule IncomeAccountRef do
    @derive Jason.Encoder
    defstruct [:value]
  end

  defmodule CustomerRef do
    @derive Jason.Encoder
    defstruct [:value]
  end

  defmodule TxnTaxDetail do
    @derive Jason.Encoder
    defstruct [:TotalTax, :TxnTaxCodeRef]
  end

  defmodule TxnTaxCodeRef do
    @derive Jason.Encoder
    defstruct [:value]
  end

  defmodule PaymentMethodRef do
    @derive Jason.Encoder
    defstruct [:value]
  end

  defmodule ClassRef do
    @derive Jason.Encoder
    defstruct [:value, :name]
  end

  defmodule DepartmentRef do
    @derive Jason.Encoder
    defstruct [:value]
  end

  defmodule LinkedTxn do
    @derive Jason.Encoder
    defstruct [:TxnId, :TxnType]
  end

  defmodule Line do
    defstruct [:keyword_list]
    def new(keyword_list), do: %__MODULE__{keyword_list: keyword_list}

    defimpl Jason.Encoder do
      def encode(%{keyword_list: keyword_list}, opts) do
        Jason.Encode.keyword(keyword_list, opts)
      end
    end
  end

  defmodule CustomizedField do
    @derive Jason.Encoder
    defstruct [:DefinitionId, :Name, :StringValue, Type: "StringType"]
  end

  def encode_query_params_post(%{name: name, first_name: first_name, last_name: last_name}) do
    {:ok, params} =
      Jason.encode(%{
        DisplayName: name,
        Suffix: "",
        Title: "",
        MiddleName: "",
        FamilyName: last_name,
        GivenName: first_name
      })
    params
  end

  def encode_item_query_params(%{name: name, sales_account_id: sales_account_id, parent_id: parent_item_id}) do
    Jason.encode!(%{
      Name: name,
      Type: "Service",
      IncomeAccountRef: %IncomeAccountRef{value: sales_account_id},
      SubItem: true,
      ParentRef: %ItemRef{value: parent_item_id}
    })
  end

  def encode_item_query_params(%{name: name, sales_account_id: sales_account_id}) do
    Jason.encode!(%{
      Name: name,
      Type: "Service",
      IncomeAccountRef: %IncomeAccountRef{value: sales_account_id}
    })
  end

  defp encode_custom_field(%{"label" => field_name, "value" => value}) do
    %{definition_id: definition_id} = field_name
    %CustomizedField{DefinitionId: definition_id, StringValue: value, Name: field_name}
  end

  def encode_line(%{item_total: item_total, qbo_item_id: qbo_item_id, class_id: class_id, class_name: class_name, quantity: quantity}, %{include_sales_tax: false} = _company) do
    Line.new([
      DetailType: "SalesItemLineDetail",
      Amount: item_total,
      SalesItemLineDetail: %SalesItemLineDetail{
        ItemRef: %ItemRef{value: qbo_item_id},
        ClassRef: %ClassRef{value: class_id, name: class_name},
        Qty: "#{quantity}"
      }
    ])
  end

  def encode_line(%{item_total: item_total, qbo_item_id: qbo_item_id, class_id: class_id, class_name: class_name, quantity: quantity}, %{include_sales_tax: true} = _company) do
    Line.new([
      DetailType: "SalesItemLineDetail",
      Amount: item_total,
      SalesItemLineDetail: %SalesItemLineDetail{
        ItemRef: %ItemRef{value: qbo_item_id},
        ClassRef: %ClassRef{value: class_id, name: class_name},
        TaxCodeRef: %TaxCodeRef{value: "Tax"},
        Qty: "#{quantity}"
      }
    ])
  end

  def encode_line(%{item_total: item_total, qbo_item_id: qbo_item_id, quantity: quantity}, %{include_sales_tax: true} = _company) do
    Line.new([
      DetailType: "SalesItemLineDetail",
      Amount: item_total,
      SalesItemLineDetail: %SalesItemLineDetail{
        ItemRef: %ItemRef{value: qbo_item_id},
        Qty: "#{quantity}",
        TaxCodeRef: %TaxCodeRef{value: "Tax"}
      }
    ])
  end

  def encode_line(%{item_total: item_total, qbo_item_id: qbo_item_id, quantity: quantity}, %{include_sales_tax: false} = _company) do
    Line.new([
      DetailType: "SalesItemLineDetail",
      Amount: item_total,
      SalesItemLineDetail: %SalesItemLineDetail{
        ItemRef: %ItemRef{value: qbo_item_id},
        Qty: "#{quantity}"
      }
    ])
  end

  def encode_invoice(line_items, customer_qbo_id, invoice_number, invoice_date, due_date, taxes, _company, custom_fields \\ [])
  def encode_invoice(line_items, customer_qbo_id, invoice_number, invoice_date, due_date, _taxes, %{include_sales_tax: false} = company, custom_fields) do
    invoice = %{
      Line: Enum.map(line_items, fn(line_item) -> encode_line(line_item, company) end),
      CustomerRef: %CustomerRef{value: customer_qbo_id},
      DocNumber: doc_number(invoice_number),
      DueDate: due_date,
      TxnDate: invoice_date
    }
    encode_custom_fields(invoice, custom_fields)
  end

  def encode_invoice(line_items, customer_qbo_id, invoice_number, invoice_date, due_date, taxes, %{include_sales_tax: true} = company, custom_fields) do
    invoice = %{
      Line: Enum.map(line_items, fn(line_item) -> encode_line(line_item, company) end),
      CustomerRef: %CustomerRef{value: customer_qbo_id},
      DocNumber: doc_number(invoice_number),
      DueDate: due_date,
      TxnDate: invoice_date,
      TxnTaxDetail: %TxnTaxDetail{
        TxnTaxCodeRef: %TxnTaxCodeRef{value: 4},
        TotalTax: total_tax_amount(taxes)
      }
    }
    encode_custom_fields(invoice, custom_fields)
  end

  def doc_number(invoice_number) do
    "1#{invoice_number}"
  end

  defp total_tax_amount(taxes) do
    Enum.reduce(taxes, 0, fn(tax, sum) -> tax["tax_amount"] + sum end)
  end

  def encode_custom_fields(invoice, custom_fields) do
    if has_property_custom_field?(custom_fields) do
      Map.put(invoice, "DepartmentRef", %DepartmentRef{value: department_custom_field_department_id(custom_fields)})
    else
      invoice
    end
  end

  def filtered_custom_fields(fields, %{zoho_custom_fields: zoho_custom_fields} = _company) do
    filtered = Enum.filter(fields, &(String.downcase(&1["label"])) in Enum.map(zoho_custom_fields, fn(field) -> String.downcase(field) end))
    Enum.filter(filtered, fn(field) ->  field["label"] !== @special_property_custom_field end)
  end

  def has_property_custom_field?(fields), do: Enum.any?(fields, &(&1["label"] == @special_property_custom_field))

  def department_custom_field_department_id(fields) do
    department_name = Enum.find(fields, &(&1["label"] == @special_property_custom_field))
    department = File.get_department_by_name(department_name["value"])
    if department, do: department.quickbooks_id, else: nil
  end

  def encode_query_params_post_credit_note({line_items, zoho_ref_num, %{qbo_id: customer_qbo_id}}) do
    Jason.encode!(%{
      DocNumber: zoho_ref_num,
      Line: Enum.map(line_items, fn(line_item) -> encode_line(line_item, %{include_sales_tax: false}) end),
      CustomerRef: %CustomerRef{value: customer_qbo_id}
    })
  end

  def encode_query_params_post_invoice({line_items, %{qbo_id: customer_qbo_id}, zoho_invoice_number, _custom_fields = [], invoice_date, due_date, taxes, company}) do
    encoded_params = Jason.encode(encode_invoice(line_items, customer_qbo_id, zoho_invoice_number, invoice_date, due_date, taxes, company))

    case encoded_params do
      {:ok, encoded_params} -> encoded_params
      {:error, error} -> IO.inspect(error)
    end
  end

  def encode_query_params_post_invoice({line_items, %{qbo_id: customer_qbo_id}, zoho_invoice_number, custom_fields = [_|_], invoice_date, due_date, taxes, company}) do
    encoded_params =
      encode_invoice(line_items, customer_qbo_id, zoho_invoice_number, invoice_date, due_date, taxes, company, custom_fields)
      |> Map.put("CustomField", Enum.map(filtered_custom_fields(custom_fields, company), &encode_custom_field/1))
      |> Jason.encode()

    case encoded_params do
      {:ok, encoded_params} -> encoded_params
      {:error, error} -> IO.inspect(error)
    end
  end

  def encode_query_params_update_invoice({quickbooks_invoice_id, sync_token, line_items, %{qbo_id: customer_qbo_id}, zoho_invoice_number, custom_fields, invoice_date, due_date, taxes, company}) do
    {line_items, %{qbo_id: customer_qbo_id}, zoho_invoice_number, custom_fields, invoice_date, due_date, taxes, company}
    |> encode_query_params_post_invoice()
    |> Jason.decode!()
    |> Map.put(:Id, quickbooks_invoice_id)
    |> Map.put(:SyncToken, sync_token)
    |> Map.put(:sparse, true)
    |> Jason.encode!()
  end

  def encode_query_params_void_invoice({quickbooks_invoice_id, sync_token}) do
    Jason.encode!(%{Id: quickbooks_invoice_id, SyncToken: sync_token})
  end

  def encode_query_params_post_payment({invoice_payment, quickbooks_invoice_id, contact, company_id}) do
    line = Line.new([
      Amount: invoice_payment.amount,
      LinkedTxn: [%LinkedTxn{
        TxnId: quickbooks_invoice_id,
        TxnType: "Invoice"
      }]
    ])

    %{method_id: method_id} = find_or_create_payment_method(invoice_payment, company_id)

    encoded_params =
      Jason.encode(%{
        Line: [line],
        TotalAmt: invoice_payment.amount,
        TxnDate: invoice_payment.date,
        PaymentMethodRef: %PaymentMethodRef{value: method_id},
        CustomerRef: %CustomerRef{value: contact.qbo_id}
      })

    case encoded_params do
      {:ok, encoded_params} -> encoded_params
      {:error, error} -> IO.inspect(error)
    end
  end

  def find_or_create_payment_method(invoice_payment, company_id) do
    with %{method_id: method_id} <- File.get_payment_method_by_mode(invoice_payment) do
      %{method_id: method_id}
    else
      nil ->
        {:ok, qbo_payment_method} = Api.create_payment_method(invoice_payment.payment_mode)
        {:ok, payment_method} = File.get_or_insert_payment_method(qbo_payment_method)
        %{method_id: payment_method.method_id}
    end
  end

  def encode_query_params_post_payment_method(payment_method) do
    encoded_params = Jason.encode(%{Name: payment_method})

    case encoded_params do
      {:ok, encoded_params} -> encoded_params
      {:error, error} -> IO.inspect(error)
    end
  end
end
