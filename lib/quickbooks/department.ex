defmodule Quickbooks.Department do
  use Ecto.Schema
  import Ecto.Changeset

  schema "quickbooks_departments" do
    field :quickbooks_id, :string
    field :name, :string
    timestamps()
  end

  @doc false
  def changeset(department, attrs) do
    department
    |> cast(attrs, [:quickbooks_id, :name])
    |> validate_required([:quickbooks_id, :name])
    |> unique_constraint([:quickbooks_id])
  end
end
