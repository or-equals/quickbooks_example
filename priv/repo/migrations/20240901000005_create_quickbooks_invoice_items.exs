defmodule Quickbooks.Repo.Migrations.CreateQuickbooksInvoiceItems do
  use Ecto.Migration

  def change do
    create table(:quickbooks_invoice_items) do
      add :description, :string
      add :income_account_ref_name, :string
      add :income_account_ref_value, :string
      add :name, :string, null: false
      add :item_id, :string, null: false
      add :type, :string
      add :unit_price, :decimal, precision: 15, scale: 2
      add :company_id, references(:companies, column: :company_id, on_delete: :delete_all), null: false

      timestamps()
    end

    create unique_index(:quickbooks_invoice_items, [:name])
    create unique_index(:quickbooks_invoice_items, [:item_id])
    create index(:quickbooks_invoice_items, [:company_id])
  end
end