defmodule TemboCpas.Tenants.CompanyToken do
  use Ecto.Schema
  import Ecto.Changeset

  schema "company_tokens" do
    field :access_token, :string
    field :refresh_token, :string
    field :service, Ecto.Enum, values: [:quickbooks]
    field :realm_id, :string
    belongs_to :company, Quickbooks.Company, references: :company_id

    timestamps()
  end

  def quickbooks_changeset(token, attrs) do
    token
    |> cast(attrs, [:access_token, :refresh_token, :company_id, :realm_id])
    |> validate_required([:access_token, :refresh_token, :company_id, :realm_id])
    |> put_change(:service, :quickbooks)
  end

  def update_access_changeset(token, attrs) do
    token
    |> cast(attrs, [:access_token, :refresh_token])
    |> validate_required([:access_token])
  end
end
