defmodule Quickbooks.Repo.Migrations.CreateQuickbooksClasses do
  use Ecto.Migration

  def change do
    create table(:quickbooks_classes) do
      add :quickbooks_id, :string, null: false
      add :name, :string, null: false
      add :company_id, references(:companies, column: :company_id, on_delete: :delete_all), null: false

      timestamps()
    end

    create unique_index(:quickbooks_classes, [:quickbooks_id])
    create index(:quickbooks_classes, [:company_id])
  end
end