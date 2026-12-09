defmodule OpenSbc.Verification.Application.VerificationRepository do
  @moduledoc false

  alias OpenSbc.Verification.Domain.Verification

  @callback fetch(sandbox_id :: pos_integer()) :: {:ok, Verification.t()} | {:error, :not_found}
  @callback ensure(sandbox_id :: pos_integer(), domain :: String.t()) :: {:ok, Verification.t()}
  @callback save(Verification.t()) :: :ok
  @callback due_for_recheck(checked_before :: DateTime.t(), limit :: pos_integer()) ::
              [{Verification.t(), website_url :: String.t() | nil}]
  @callback touch(sandbox_id :: pos_integer(), checked_at :: DateTime.t()) :: :ok

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
