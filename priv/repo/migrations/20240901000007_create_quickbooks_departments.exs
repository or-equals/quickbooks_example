defmodule Quickbooks.Repo.Migrations.CreateQuickbooksDepartments do
  use Ecto.Migration

  def change do
    create table(:quickbooks_departments) do
      add :quickbooks_id, :string, null: false
      add :name, :string, null: false
      add :company_id, references(:companies, column: :company_id, on_delete: :delete_all), null: false

      timestamps()
    end

    create unique_index(:quickbooks_departments, [:quickbooks_id])
    create index(:quickbooks_departments, [:company_id])
  end
end