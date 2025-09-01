defmodule Quickbooks.Repo.Migrations.CreateCompanyTokens do
  use Ecto.Migration

  def change do
    create table(:company_tokens) do
      add :access_token, :string, null: false
      add :refresh_token, :string, null: false
      add :service, :string, null: false
      add :realm_id, :string, null: false
      add :company_id, references(:companies, column: :company_id, on_delete: :delete_all), null: false

      timestamps()
    end

    create index(:company_tokens, [:company_id])
    create check_constraint(:company_tokens, :service_must_be_quickbooks, check: "service = 'quickbooks'")
  end
end