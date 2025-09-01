defmodule Quickbooks.InvoiceItem do
  use Ecto.Schema
  import Ecto.Changeset

  schema "quickbooks_invoice_items" do
    field :description, :string
    field :income_account_ref_name, :string
    field :income_account_ref_value, :string
    field :name, :string
    field :item_id, :string
    field :type, :string
    field :unit_price, :decimal
    timestamps()
  end

  @doc false
  def changeset(quickbooks_invoice_item, attrs) do
    quickbooks_invoice_item
    |> cast(attrs, [:unit_price, :name, :description, :item_id, :income_account_ref_name, :income_account_ref_value, :type])
    |> validate_required([:item_id, :name])
    |> unique_constraint([:name])
    |> unique_constraint([:item_id])
  end
end
