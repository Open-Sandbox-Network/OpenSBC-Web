defmodule OpenSbc.Support.Application.SupportRepository do
  @moduledoc false

  @callback search_public(String.t(), pos_integer()) :: [map()]
  @callback create(map()) :: {:ok, pos_integer()} | {:error, term()}
  @callback create_with_diagnostics(
              map(),
              boolean(),
              pos_integer(),
              (list(map()) -> String.t())
            ) :: {:ok, pos_integer()} | {:error, term()}
  @callback fetch(pos_integer()) :: {:ok, map()} | {:error, :not_found}
  @callback list_for_user(pos_integer()) :: [map()]
  @callback list_status(String.t(), pos_integer(), non_neg_integer()) :: [map()]
  @callback replies(pos_integer(), boolean()) :: [map()]
  @callback add_reply(map()) :: :ok | {:error, term()}
  @callback set_status(pos_integer(), String.t()) :: :ok | {:error, :not_found}
  @callback set_diagnostic_consent(pos_integer(), boolean()) :: :ok | {:error, term()}
  @callback diagnostic_consent?(pos_integer()) :: boolean()
  @callback record_server_error(pos_integer(), String.t(), pos_integer()) ::
              :ok | {:error, term()}
  @callback recent_diagnostics(pos_integer(), pos_integer()) :: [map()]
  @callback prune_diagnostics(DateTime.t()) :: non_neg_integer()
  @callback sandbox_owner?(pos_integer()) :: boolean()
  @callback set_account_consent(pos_integer(), pos_integer(), boolean()) ::
              :ok | {:error, :not_found | :not_owner}
  @callback account_snapshot(pos_integer(), pos_integer()) :: {:ok, map()} | {:error, :not_found}
  @callback account_access_events(pos_integer(), pos_integer()) :: [map()]

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
