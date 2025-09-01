defmodule Quickbooks do
  @moduledoc """
  Documentation for `Quickbooks`.
  """
  
  use Application

  def start(_type, _args) do
    children = [
      Quickbooks.Repo
    ]

    opts = [strategy: :one_for_one, name: Quickbooks.Supervisor]
    Supervisor.start_link(children, opts)
  end
end
