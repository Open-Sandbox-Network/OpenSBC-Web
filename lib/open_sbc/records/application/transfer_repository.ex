defmodule OpenSbc.Records.Application.TransferRepository do
  @moduledoc false

  alias OpenSbc.Records.Domain.Transfer

  @callback user_by_username(String.t()) :: %{id: pos_integer(), username: String.t()} | nil
  @callback usernames([pos_integer()]) :: %{pos_integer() => String.t()}
  @callback create(Transfer.t(), DateTime.t()) :: {:ok, Transfer.t()} | {:error, :already_pending}
  @callback get(term()) :: Transfer.t() | nil
  @callback open_for_sandbox(pos_integer(), DateTime.t()) :: Transfer.t() | nil
  @callback incoming(pos_integer(), DateTime.t()) :: [Transfer.t()]
  @callback resolve(pos_integer(), Transfer.status(), DateTime.t()) :: :ok

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
