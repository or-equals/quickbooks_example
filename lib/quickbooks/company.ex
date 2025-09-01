defmodule Quickbooks.Company do
  use Ecto.Schema
  import Ecto.Changeset

  alias Companies.CompanyToken
  alias Quickbooks.{Class,CustomField,Department,InvoiceItem,PaymentMethod}

  @derive {Phoenix.Param, key: :company_id}
  @primary_key {:company_id, :id, autogenerate: true}
  schema "companies" do
    field :name, :string
    field :qbo_client_id, :string
    field :ghost_fields, :string, virtual: true
    field :include_sales_tax, :boolean, default: false
    field :qbo_client_secret, :string, redact: true
    field :reauthenticate_email_sent, :naive_datetime

    has_many :tokens, CompanyToken, foreign_key: :company_id
    has_many :quickbooks_classes, Class, foreign_key: :company_id
    has_many :quickbooks_items, InvoiceItem, foreign_key: :company_id
    has_many :quickbooks_custom_fields, CustomField, foreign_key: :company_id
    has_many :quickbooks_departments, Department, foreign_key: :company_id
    has_many :quickbooks_payment_methods, PaymentMethod, foreign_key: :company_id
    timestamps()
  end

  def changeset(company, attrs) do
    company
    |> cast(
      attrs,
      [
        :name,
        :qbo_client_id,
        :qbo_client_secret,
        :include_sales_tax,
        :ghost_fields
      ]
    )
    |> validate_name()
    |> validate_secrets()
    |> validate_custom_fields()
  end

  defp validate_name(changeset) do
    changeset
    |> validate_required([:name])
    |> unsafe_validate_unique(:name, Quickbooks.Repo)
    |> unique_constraint(:name)
  end

  defp validate_custom_fields(changeset) do
    changeset = validate_change(changeset, :ghost_fields, &validate_custom_field/2)

    if changeset.valid? do
      fields = get_change(changeset, :ghost_fields)
      changeset
      |> delete_change(:ghost_fields)
    else
      changeset
    end
  end

  defp validate_custom_field(_, fields) do
    cond do
      length(String.split(fields, ",")) > 3 -> [ghost_fields: "maximum of 3 fields"]
      true -> []
    end
  end

  def enumerize_and_trim(nil), do: []
  def enumerize_and_trim(fields) do
    fields
    |> String.split(",")
    |> Enum.map(&String.trim/1)
    |> Enum.filter(&(String.length(&1) > 0))
  end

  defp validate_secrets(changeset) do
    changeset
    |> hash_qbo()
  end

  defp hash_qbo(changeset) do
    secret = get_change(changeset, :qbo_client_secret)
    if secret && changeset.valid? do
      changeset
      |> delete_change(:qbo_client_secret)
      |> put_change(:qbo_client_secret, encrypt(secret))
    else
      changeset
    end
  end

  defp encrypt(secret) do
    Plug.Crypto.encrypt(get_keybase(), "tembo_cpas", secret, [max_age: :infinity])
  end

  def decrypt(ciphertext) do
    Plug.Crypto.decrypt(get_keybase(), "tembo_cpas", ciphertext)
  end

  defp get_keybase, do: Application.fetch_env!(:tembo_cpas, :secret_key_base)
end
