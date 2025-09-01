defmodule Quickbooks.Repo.Migrations.CreateQuickbooksCustomFields do
  use Ecto.Migration

  def change do
    create table(:quickbooks_custom_fields) do
      add :definition_id, :string, null: false
      add :name, :string, null: false
      add :company_id, references(:companies, column: :company_id, on_delete: :delete_all), null: false

      timestamps()
    end

    create unique_index(:quickbooks_custom_fields, [:definition_id])
    create index(:quickbooks_custom_fields, [:company_id])
  end
end