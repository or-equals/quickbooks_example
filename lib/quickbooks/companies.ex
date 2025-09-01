defmodule Quickbooks.Companies do
  import Ecto.Query, warn: false
  alias Quickbooks.Repo
  alias Quickbooks.Company
  alias Quickbooks.CompanyToken

  def list_companies do
    query =(from c in Company, order_by: c.company_id)
    Repo.all(query)
  end

  def get_company!(id) do
    Repo.get!(Company, id)
    |> Repo.preload([:users])
    |> populate_custom_fields()
  end

  def get_company_with_users!(id) do
    Repo.get!(Company, id)
    |> Repo.preload([:users])
  end

  def create_company(attrs \\ %{}) do
    %Company{}
    |> Company.changeset(attrs)
    |> Repo.insert()
  end

  defp populate_custom_fields(%Company{} = company) do
    Map.put(company, :ghost_fields, Enum.join(company.zoho_custom_fields, ", "))
  end

  def change_company(%Company{} = company, attrs \\ %{}) do
    Company.changeset(company, attrs)
  end

  def update_company(%Company{} = company, attrs) do
    company
    |> Company.changeset(attrs)
    |> Repo.update()
  end

  def delete_company(%Company{} = company) do
    Repo.delete(company)
  end

  def is_connected?(id), do: !!get_token(id, :zoho) and !!get_token(id, :quickbooks)

  def create_zoho_token(attrs, company_id) do
    get_upsert_token(:zoho, company_id)
    |> CompanyToken.zoho_changeset(attrs)
    |> Repo.insert_or_update()
  end

  def create_quickbooks_token(attrs, company_id) do
    get_upsert_token(:quickbooks, company_id)
    |> CompanyToken.quickbooks_changeset(attrs)
    |> Repo.insert_or_update()
  end

  defp get_upsert_token(service, company_id) do
    case get_token(service) do
      nil -> get_company!(company_id) |> Ecto.build_assoc(:tokens)
      token -> token
    end
  end

  def update_access_token(token, attrs) do
    token
    |> CompanyToken.update_access_changeset(attrs)
    |> Repo.update!()
  end

  def get_token(service) do
    from(t in CompanyToken, where: t.service == ^service)
    |> Repo.one()
  end

  def get_token(id, service) do
    from(t in CompanyToken, where: t.service == ^service)
    |> Repo.one([company_id: id])
  end

  def get_token_field!(service, field) do
    get_token(service) |> Map.get(field)
  end

  def get_company_env!(env) do
    Repo.get!(Company, Repo.get_tenant_id())
    |> Map.get(env)
  end

  def get_company_secret!(secret) do
    {:ok, data} =
    get_company_env!(secret)
    |> Company.decrypt()
    data
  end
end
