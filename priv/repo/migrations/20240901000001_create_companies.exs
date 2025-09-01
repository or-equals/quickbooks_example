defmodule Quickbooks.Repo.Migrations.CreateCompanies do
  use Ecto.Migration

  def change do
    create table(:companies, primary_key: false) do
      add :company_id, :serial, primary_key: true
      add :name, :string, null: false
      add :qbo_client_id, :string
      add :include_sales_tax, :boolean, default: false, null: false
      add :qbo_client_secret, :string
      add :reauthenticate_email_sent, :naive_datetime

      timestamps()
    end

    create unique_index(:companies, [:name])
  end
end