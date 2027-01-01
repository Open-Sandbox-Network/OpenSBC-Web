defmodule OpenSbc.Input.Domain.InternalPath do
  @moduledoc false

  def valid?(value) when is_binary(value) do
    byte_size(value) <= 500 and
      Regex.match?(~r{\A/(?!/)[A-Za-z0-9/_-]*(?:#[A-Za-z0-9_-]+)?\z}, value)
  end

  def valid?(_value), do: false
end
