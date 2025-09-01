defmodule Quickbooks.Client do
  use Tesla

  plug Tesla.Middleware.FormUrlencoded
  plug Tesla.Middleware.JSON

  def query(encoded_query_params) do
    {:ok, response} = get(client(), qbo_path() <> "/query?#{encoded_query_params}&minorversion=75")
    response
  end

  def get_account_preferences() do
    {:ok, response} = get(client(), qbo_path() <> "/preferences")
    response
  end

  def create_contact(encoded_query_params) do
    {:ok, response} = post(client(), qbo_path() <> "/customer", encoded_query_params)
    response
  end

  def create_item(encoded_query_params) do
    {:ok, response} = post(client(), qbo_path() <> "/item", encoded_query_params)
    response
  end

  def create_credit_memo(encoded_query_params) do
    {:ok, response} = post(client(), qbo_path() <> "/creditmemo", encoded_query_params)
    response
  end

  def create_invoice(encoded_query_params) do
    {:ok, response} = post(client(), qbo_path() <> "/invoice", encoded_query_params)
    response
  end

  def update_invoice(encoded_query_params) do
    create_invoice(encoded_query_params)
  end

  def void_invoice(encoded_query_params) do
    {:ok, response} = post(client(), qbo_path() <> "/invoice?operation=void", encoded_query_params)
    response
  end

  def create_invoice_payment(encoded_query_params) do
    {:ok, response} = post(client(), qbo_path() <> "/payment", encoded_query_params)
    response
  end

  def create_payment_method(encoded_query_params) do
    {:ok, response} = post(client(), qbo_path() <> "/paymentmethod", encoded_query_params)
    response
  end

  defp base_url, do: Application.get_env(:quickbooks, :api_url)
  defp quickbooks_company_id(), do: Application.get_env(:quickbooks, :realm_id)
  defp qbo_path(), do: "/v3/company/#{quickbooks_company_id()}"

  defp client() do
    Tesla.client([
      {Tesla.Middleware.BaseUrl, base_url()},
      {Tesla.Middleware.Headers, generate_headers()}
    ])
  end

  defp generate_headers do
    [
      {"Authorization", "Bearer #{Application.get_env(:quickbooks, :access_token)}"},
      {"Content-Type", "application/json"},
      {"Accept", "application/json"}
    ]
  end
end
