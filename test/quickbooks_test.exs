defmodule QuickbooksTest do
  use ExUnit.Case
  doctest Quickbooks

  test "greets the world" do
    assert Quickbooks.hello() == :world
  end
end
