defmodule Quickbooks.Repo do
  use Ecto.Repo,
    otp_app: :quickbooks,
    adapter: Ecto.Adapters.Postgres
end