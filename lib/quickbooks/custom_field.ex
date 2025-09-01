defmodule Quickbooks.CustomField do
  use Ecto.Schema
  import Ecto.Changeset

  schema "quickbooks_custom_fields" do
    field :definition_id, :string
    field :name, :string

    timestamps()
  end

  @doc false
  def changeset(custom_field, attrs) do
    custom_field
    |> cast(attrs, [:definition_id, :name])
    |> validate_required([:definition_id, :name])
    |> unique_constraint([:definition_id])
  end
end
