defmodule Quickbooks.Class do
  use Ecto.Schema
  import Ecto.Changeset

  schema "quickbooks_classes" do
    field :quickbooks_id, :string
    field :name, :string
    timestamps()
  end

  @doc false
  def changeset(class, attrs) do
    class
    |> cast(attrs, [:quickbooks_id, :name])
    |> validate_required([:quickbooks_id, :name])
    |> unique_constraint([:quickbooks_id])
  end
end
