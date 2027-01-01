defmodule OpenSbc.Community.Application.JobRepository do
  @moduledoc false

  @type job :: %{
          id: pos_integer(),
          sandbox_id: pos_integer(),
          author_id: pos_integer(),
          position_type: String.t(),
          custom_position: String.t() | nil,
          title: String.t(),
          description: String.t(),
          requirements: String.t(),
          additional_info: String.t() | nil,
          application_method: String.t(),
          compensation_type: String.t(),
          compensation_details: String.t() | nil,
          status: String.t(),
          ats_enabled: boolean(),
          deadline: Date.t() | nil,
          closed_at: DateTime.t() | nil,
          inserted_at: DateTime.t(),
          updated_at: DateTime.t(),
          sandbox_name: String.t(),
          sandbox_slug: String.t(),
          sandbox_icon_file: String.t() | nil
        }

  @callback list_for_sandbox(
              sandbox_id :: pos_integer(),
              include_all :: boolean(),
              offset :: non_neg_integer(),
              limit :: pos_integer()
            ) :: [job()]
  @callback count_not_open(sandbox_id :: pos_integer()) :: non_neg_integer()
  @callback board(
              position :: String.t() | nil,
              today :: Date.t(),
              offset :: non_neg_integer(),
              limit :: pos_integer()
            ) :: [job()]
  @callback board_position_counts(today :: Date.t()) :: %{String.t() => non_neg_integer()}
  @callback fetch(id :: pos_integer()) :: {:ok, job()} | {:error, :not_found}
  @callback latest_created_at(sandbox_id :: pos_integer(), author_id :: pos_integer()) ::
              DateTime.t() | nil
  @callback insert(map()) :: {:ok, pos_integer()}
  @callback update(id :: pos_integer(), map()) :: :ok | {:error, :not_found}
  @callback delete(id :: pos_integer()) :: :ok

  def impl, do: OpenSbc.Adapters.of(__MODULE__)
end
