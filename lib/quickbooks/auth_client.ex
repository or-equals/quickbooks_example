defmodule TemboCpas.Quickbooks.AuthClient do
  use Tesla

  alias Tesla.Middleware.{BaseUrl,Headers}

  alias Quickbooks.Companies
  alias Quickbooks.MapUtilities

  plug Tesla.Middleware.FormUrlencoded
  plug Tesla.Middleware.JSON

  def brand_new_access_token(code, qbo_realm_id, company_id) do
    {:ok, %Tesla.Env{body: body}} = post(get_access_and_refresh_tokens_client(), "/oauth2/v1/tokens/bearer", get_access_and_refresh_tokens_query_params(code))

    body
    |> MapUtilities.to_atom_map()
    |> Map.put(:realm_id, qbo_realm_id)
    |> Companies.create_quickbooks_token(company_id)
  end

  defp get_access_and_refresh_tokens_client() do
    Tesla.client([
      {BaseUrl, "https://oauth.platform.intuit.com"},
      {Headers, [
        {"Authorization", "#{basic_auth_token()}"},
        {"Content-Type", "application/x-www-form-urlencoded"},
        {"Accept", "application/json"}
      ]}
    ])
  end

  defp get_access_and_refresh_tokens_query_params(code) do
    %{
      code: code,
      grant_type: "authorization_code",
      redirect_uri: Application.get_env(:quickbooks, :oauth_redirect_url)
    }
  end

  def refresh_access_token(immediate? \\ false) do
    token = Companies.get_token(:quickbooks)
    if immediate? || NaiveDateTime.diff(NaiveDateTime.utc_now(), Map.get(token, :updated_at)) > 2700 do
      access_token(token)
    else
      Map.get(token, :access_token)
    end
  end

  defp access_token(_company_token, num_iterations \\ 1)
  defp access_token(_company_token, _num_iterations = 3), do: {:error, "error"}
  defp access_token(company_token, num_iterations) do
    {:ok, %Tesla.Env{body: body}} = post(
      refresh_access_token_client(),
      "/oauth2/v1/tokens/bearer",
      refresh_access_token_query_params(Map.get(company_token, :refresh_token))
    )
    case body do
      %{"error" => _error} ->
        access_token(company_token, num_iterations + 1)
      _ ->
        %{access_token: token} = Companies.update_access_token(company_token, body)
        token
    end
  end

  defp refresh_access_token_client() do
    Tesla.client([
      {BaseUrl, "https://oauth.platform.intuit.com"},
      {Headers, [
        {"Authorization", "#{basic_auth_token()}"},
        {"Content-Type", "application/x-www-form-urlencoded"},
        {"Accept", "application/json"}
      ]}
    ])
  end

  defp refresh_access_token_query_params(refresh_token) do
    %{
      refresh_token: refresh_token,
      grant_type: "refresh_token"
    }
  end

  def basic_auth_token() do
    id = Companies.get_company_env!(:qbo_client_id)
    secret = Companies.get_company_secret!(:qbo_client_secret)
    "Basic #{Base.encode64(id<>~s(:)<>secret)}"
  end
end
