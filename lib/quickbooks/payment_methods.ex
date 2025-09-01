defmodule Quickbooks.PaymentMethod do
  use Ecto.Schema
  import Ecto.Changeset

  schema "quickbooks_payment_methods" do
    field :active, :boolean, default: false
    field :method_id, :string
    field :name, :string
    field :type, :string

    timestamps()
  end

  @doc false
  def changeset(quickbooks_payment_method, attrs) do
    quickbooks_payment_method
    |> cast(attrs, [:name, :active, :type, :method_id])
    |> validate_required([:name, :active, :type, :method_id])
    |> unique_constraint([:name])
  end
end
