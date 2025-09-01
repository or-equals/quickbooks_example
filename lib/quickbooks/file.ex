defmodule Quickbooks.File do
  import Ecto.Query, warn: false
  alias Repo
  alias Quickbooks.{Class,CustomField,Department,InvoiceItem,PaymentMethod}

  @doc """
  invoice_item logic
  """

  def get_quickbooks_invoice_item!(id), do: Repo.get!(InvoiceItem, id)

  def get_item_by_item_id(invoice_item_id) do
    case Repo.one(from(i in InvoiceItem, where: i.item_id == ^invoice_item_id)) do
      %InvoiceItem{} = invoice_item -> {:ok, invoice_item}
      nil -> {:error, :not_found}
    end
  end

  def get_invoice_item_by_name(name) do
    case Repo.one(from(i in InvoiceItem, where: ilike(i.name, ^name))) do
      %InvoiceItem{} = invoice_item -> {:ok, invoice_item}
      nil -> {:error, :not_found}
    end
  end

  def upsert_item(%{item_id: item_id, name: name} = attrs, company) do
    on_conflict = [
      on_conflict: [set: [name: name, item_id: item_id]],
      conflict_target: [:item_id, :company_id]
    ]
    company
    |> Ecto.build_assoc(:quickbooks_items)
    |> InvoiceItem.changeset(attrs)
    |> Repo.insert(on_conflict)
  end

  @doc """
  custom_field logic
  """

  def get_custom_field!(id), do: Repo.get!(CustomField, id)

  def upsert_custom_field(%{definition_id: definition_id, name: name} = attrs, company) do
    on_conflict = [
      on_conflict: [set: [name: name, definition_id: definition_id]],
      conflict_target: [:definition_id, :company_id]
    ]
    company
    |> Ecto.build_assoc(:quickbooks_custom_fields)
    |> CustomField.changeset(attrs)
    |> Repo.insert(on_conflict)
  end

  def get_field_by_name(name), do: from(c in CustomField, where: ilike(c.name, ^name)) |> Repo.one()

  @doc """
  department logic
  """

  def get_department_by_name(name), do: from(d in Department, where: ilike(d.name, ^name)) |> Repo.one()

  def upsert_department(department_attrs, company) do
    on_conflict = [
      on_conflict: [set: [name: department_attrs.name, quickbooks_id: department_attrs.quickbooks_id]],
      conflict_target: [:quickbooks_id, :company_id]
    ]
    company
    |> Ecto.build_assoc(:quickbooks_departments)
    |> Department.changeset(department_attrs)
    |> Repo.insert(on_conflict)
  end


  @doc """
  payment_method logic
  """

  def get_payment_method_by_mode(invoice_payment), do: Repo.get_by(PaymentMethod, name: invoice_payment.payment_mode)

  def get_method_by_method_id(method_id, company_id) do
    query = from(m in PaymentMethod,
      where: m.method_id == ^method_id,
      where: m.company_id == ^company_id
    )
    case Repo.one(query) do
      %PaymentMethod{} = quickbooks_payment_method -> {:ok, quickbooks_payment_method}
      nil -> {:error, :not_found}
    end
  end

  def create_payment_method(method, company) do
    company
    |> Ecto.build_assoc(:quickbooks_payment_methods)
    |> PaymentMethod.changeset(method)
    |> Repo.insert()
  end

  def get_or_insert_payment_method(%{method_id: method_id} = method, %{company_id: c_id} = company) do
    case get_method_by_method_id(method_id, c_id) do
      {:error, :not_found} -> create_payment_method(method, company)
      {:ok, attrs} -> {:ok, attrs}
    end
  end

  @doc """
  class logic
  """

  def upsert_class(class_attrs, company) do
    on_conflict = [
      on_conflict: [set: [name: class_attrs.name, quickbooks_id: class_attrs.quickbooks_id]],
      conflict_target: [:quickbooks_id, :company_id]
    ]
    company
    |> Ecto.build_assoc(:quickbooks_classes)
    |> Department.changeset(class_attrs)
    |> Repo.insert(on_conflict)
  end

  def get_class_by_name(name) when not is_nil(name) do
    case Repo.one(from(c in Class, where: c.name == ^name)) do
      %Class{} = class -> {:ok, class}
      nil -> {:error, :not_found}
    end
  end

end
