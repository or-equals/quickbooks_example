import Config

config :quickbooks, Quickbooks.Repo,
  database: "quickbooks_dev",
  username: "postgres",
  password: "postgres",
  hostname: "localhost",
  show_sensitive_data_on_connection_error: true,
  pool_size: 10

config :quickbooks, ecto_repos: [Quickbooks.Repo]