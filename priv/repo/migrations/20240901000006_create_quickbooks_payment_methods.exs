defmodule Quickbooks.Repo.Migrations.CreateQuickbooksPaymentMethods do
  use Ecto.Migration

  def change do
    create table(:quickbooks_payment_methods) do
      add :active, :boolean, default: false, null: false
      add :method_id, :string, null: false
      add :name, :string, null: false
      add :type, :string, null: false
      add :company_id, references(:companies, column: :company_id, on_delete: :delete_all), null: false

      timestamps()
    end

    create unique_index(:quickbooks_payment_methods, [:name])
    create index(:quickbooks_payment_methods, [:company_id])
  end
end