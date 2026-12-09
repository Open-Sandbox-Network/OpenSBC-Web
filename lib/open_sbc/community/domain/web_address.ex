defmodule OpenSbc.Community.Domain.WebAddress do
  @moduledoc false

  @spec normalise(String.t(), pos_integer()) :: {:ok, String.t()} | :error
  def normalise(value, max_length) when is_binary(value) do
    with true <- byte_size(value) <= max_length,
         {:ok, %URI{scheme: scheme, host: host} = uri}
         when scheme in ["http", "https"] and is_binary(host) and host != "" <- URI.new(value),
         normalised = URI.to_string(uri),
         true <- byte_size(normalised) <= max_length do
      {:ok, normalised}
    else
      _invalid -> :error
    end
  end

  @spec safe?(term()) :: boolean()
  def safe?(value) when is_binary(value), do: String.starts_with?(value, ["https://", "http://"])
  def safe?(_value), do: false
end
